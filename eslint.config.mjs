import { defineConfig, globalIgnores } from "eslint/config";
import nextVitals from "eslint-config-next/core-web-vitals";
import nextTs from "eslint-config-next/typescript";

const eslintConfig = defineConfig([
  ...nextVitals,
  ...nextTs,
  // Override default ignores of eslint-config-next.
  globalIgnores([
    // Default ignores of eslint-config-next:
    ".next/**",
    "out/**",
    "build/**",
    "next-env.d.ts",
    ".agents/**",
    ".claude/**",
    "docs/**",
  ]),
  // Taşınan mevcut testler değişmeden korunur (tasarım 10. bölüm).
  { files: ["src/domain/plan.test.ts"], rules: { "@typescript-eslint/no-explicit-any": "off" } },
]);

export default eslintConfig;
