#!/usr/bin/env node
// Write mise's [bootstrap.packages] for this Mac from what's installed, with descriptions aligned to
// the right, between the BEGIN and END lines in config.macos.toml. VS Code extensions, which mise
// has no manager for, go to the Brewfile.
// Reads `brew bundle dump`, which lists formulae, casks, App Store apps and VS Code extensions.
// Entries that are still installed keep their values, so pins and os/env options survive a rerun.
// Uses only Node built-ins, so it runs without installing anything from npm.

import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, renameSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

// Configuration
const CONFIG = {
  // App Store apps to leave out
  // (Redacted is no longer on the App Store, so mas can't install it; get it from App Store → Purchased)
  excludedApps: ["GarageBand", "iMovie", "Keynote", "Numbers", "Pages", "Redacted"],
  // mise manager for each Brewfile entry type, and its section header
  managers: {
    brew: { prefix: "brew", header: "Formulae" },
    cask: { prefix: "brew-cask", header: "Casks" },
    mas: { prefix: "mas", header: "Mac App Store" }
  },
  // Minimum padding between entry and comment
  minPadding: 1
};

const repo = join(import.meta.dirname, "../..");
const configPath = join(repo, ".config/mise/config.macos.toml");
const begin = "# BEGIN packages written by script/update-packages";
const end = "# END packages written by script/update-packages";
const brewfilePath = join(repo, "Brewfile");
const tmpDir = mkdtempSync(join(tmpdir(), "brewfile-"));
const tmpBrewfilePath = join(tmpDir, "Brewfile");

try {
  console.error("Running brew bundle dump...");
  execFileSync(
    "brew",
    ["bundle", "dump", "--no-restart", "--file", tmpBrewfilePath],
    { stdio: ["ignore", "ignore", "inherit"] }
  );

  const dump = readFileSync(tmpBrewfilePath, "utf8");
  const config = readFileSync(configPath, "utf8");
  const start = config.indexOf(`${begin}\n`);
  const stop = config.indexOf(`${end}\n`, start);
  if (start < 0 || stop < 0) throw new Error(`config.macos.toml needs the lines "${begin}" and "${end}"`);
  const existing = readEntries(config.slice(start, stop));
  const { sections, taps } = parseBrewfile(dump, existing);

  // Keep entries the dump can't see: other managers (like apt) and env-only ones.
  const dumped = new Set(Object.values(CONFIG.managers).map(m => m.prefix));
  const other = [...existing.values()].filter(e => !dumped.has(e.manager) || /\benv\s*=/.test(e.value));
  if (other.length > 0) sections.push({ header: "Other", entries: other });

  // Write both files only once both are ready, so a failed run changes nothing.
  const vscode = dump.split("\n").filter(line => line.startsWith("vscode "));
  writeFile(configPath, `${config.slice(0, start)}${formatToml(sections, taps)}\n\n${config.slice(stop).trimEnd()}`);
  writeFile(brewfilePath, `# VS Code extensions (mise has no manager for them)\n${vscode.join("\n")}`);
} catch (error) {
  console.error("Error generating packages:", error.message);
  process.exitCode = 1;
} finally {
  rmSync(tmpDir, { recursive: true, force: true });
}

/**
 * Replace a file through a temp file beside it.
 */
function writeFile(path, content) {
  writeFileSync(`${path}.tmp`, `${content}\n`);
  renameSync(`${path}.tmp`, path);
}

/**
 * Read the entries already there: one `"manager:name" = value # comment` per line.
 */
function readEntries(toml) {
  const entries = new Map();
  let table = "";
  for (const line of toml.split("\n")) {
    if (line.startsWith("[")) table = line.trim();
    const match = line.match(/^("([^"]+)")\s*=\s*(.*?)\s*(?:#\s?(.*))?$/);
    if (table !== "[bootstrap.packages]" || !match) continue;
    const [, key, name, value, comment = ""] = match;
    entries.set(key, { key, manager: name.includes(":") ? name.split(":")[0] : "", value, comment });
  }
  return entries;
}

/**
 * Turn `brew bundle dump` output into sections of entries, taking values from existing entries.
 */
function parseBrewfile(brewfile, existing) {
  const sections = Object.fromEntries(Object.keys(CONFIG.managers).map(type => [type, []]));
  const taps = [];
  let description = "";

  for (const line of brewfile.split("\n")) {
    if (line.startsWith("#")) {
      description = line.replace(/^#\s*/, "");
      continue;
    }
    const match = line.match(/^(\w+) "([^"]+)"(?:, (?:id: )?"?([^"]*)"?)?/);
    if (!match) continue;
    const [, type, name, extra] = match;

    if (type === "tap") {
      // mise finds github.com/<owner>/homebrew-<tap> by itself; only other URLs need listing.
      if (extra) taps.push({ key: `"${name}"`, value: `"${extra}"` });
    } else if (type === "vscode") {
      // Written to the Brewfile instead.
    } else if (!CONFIG.managers[type]) {
      console.error(`Skipping ${type} "${name}": mise has no manager for it`);
    } else if (!(type === "mas" && CONFIG.excludedApps.includes(name))) {
      const key = `"${CONFIG.managers[type].prefix}:${type === "mas" ? extra : name}"`;
      const value = existing.get(key)?.value ?? '"latest"';
      existing.delete(key);
      sections[type].push({ key, value, comment: type === "mas" ? name : description });
    }
    description = "";
  }

  const result = Object.entries(sections)
    .filter(([, entries]) => entries.length > 0)
    .map(([type, entries]) => ({ header: CONFIG.managers[type].header, entries }));
  return { sections: result, taps };
}

/**
 * Format the packages, aligning comments across all entries.
 */
function formatToml(sections, taps) {
  const commented = sections.flatMap(section => section.entries).filter(e => e.comment);
  const width = Math.max(0, ...commented.map(e => `${e.key} = ${e.value}`.length)) + CONFIG.minPadding;
  const line = e => {
    const entry = `${e.key} = ${e.value}`;
    return e.comment ? `${entry.padEnd(width)}# ${e.comment}` : entry;
  };
  const header = name => `# ${name}`;

  const parts = [
    `${begin}
# Rerunning it keeps each entry's value, such as a pin or os/env options, and
# entries for other managers. Keep each entry on one line.

# Hand casks mise installs to Homebrew, so brew upgrade and brew bundle dump see them.
[bootstrap.brew]
homebrew_metadata = true`
  ];
  if (taps.length > 0) parts.push(`[bootstrap.brew.taps]\n${taps.map(t => `${t.key} = ${t.value}`).join("\n")}`);
  parts.push(
    "[bootstrap.packages]\n" +
      sections.map(s => `${header(s.header)}\n${s.entries.map(line).join("\n")}`).join("\n\n")
  );
  return parts.join("\n\n");
}
