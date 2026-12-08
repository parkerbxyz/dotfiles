import type {
  BrowserHandler,
  FinickyConfig,
} from "/Applications/Finicky.app/Contents/Resources/finicky.d.ts";

const microsoftHandler: BrowserHandler = {
  match: finicky.matchHostnames([
    "login.microsoftonline.com",
    // Finicky expands aka.ms links first, so this only matches if that fails
    "aka.ms",
    /(^|\.)microsoft\.com$/,
    /(^|\.)office365\.com$/,
    /(^|\.)office\.com$/,
    /\.microsoft$/,
    /\.sharepoint\.com$/,
    /\.msftcloudes\.com$/,
    // Consent pages that redirect to Microsoft sign-in
    /\.consent\.azure-apim\.net$/,
  ]),
  browser: "Safari",
};

export default {
  defaultBrowser: "Safari",
  options: {
    checkForUpdates: false,
  },
  handlers: [microsoftHandler],
} satisfies FinickyConfig;
