import type {
  BrowserHandler,
  FinickyConfig,
} from "/Applications/Finicky.app/Contents/Resources/finicky.d.ts";

const microsoftHandler: BrowserHandler = {
  match: finicky.matchHostnames([
    "login.microsoftonline.com",
    /\.sharepoint\.com$/,
    /\.msftcloudes\.com$/,
    // Consent pages that redirect to Microsoft sign-in
    /\.consent\.azure-apim\.net$/,
  ]),
  browser: "Safari",
};

export default {
  defaultBrowser: "Arc",
  options: {
    checkForUpdates: false,
  },
  handlers: [microsoftHandler],
} satisfies FinickyConfig;
