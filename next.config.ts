import path from "node:path";
import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  turbopack: {
    root: path.join(__dirname),
  },
  // Dev only. Next forwards browser console output to the terminal by default
  // ('warn'), which turns unrelated browser-extension noise — MetaMask's
  // contentscript.js, ObjectMultiplex orphaned stream warnings, its popup.ts
  // Cross-Origin-Opener-Policy notices — into terminal spam. Real app errors
  // are still forwarded; warnings are visible in the browser console itself.
  logging: {
    browserToTerminal: "error",
  },
};

export default nextConfig;
