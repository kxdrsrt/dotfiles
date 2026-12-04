---
description: Open web pages in VS Code's integrated browser, never in external Chrome
applyTo: "**"
---
- Always open and browse web pages in VS Code's integrated browser (`open_browser_page` and the related integrated-browser tools).
- Do not use the Playwright MCP browser tools (`mcp_playwright_browser_*`) or any command that launches the external Chrome app (for example `open -a "Google Chrome"`), unless the user explicitly asks for it.
- Let the user log in themselves; never enter credentials for them.
