# Package Update Report

Generated: 2026-12-30 02:11:38 UTC

## Summary

This report shows packages that have updates available.


## Packages with Updates

### opencode

**Status:** Ready to commit (changes detected by update script)

The update script has already updated the package files. Review the changes:

```diff
diff --git a/pkgs/opencode/default.nix b/pkgs/opencode/default.nix
index 89936a0..5e1dd68 100644
--- a/pkgs/opencode/default.nix
+++ b/pkgs/opencode/default.nix
@@ -10,7 +10,7 @@
 #   nix hash convert --hash-algo sha256 06wg50zymn83a8irbw67nir9ahn2vqszqjibcw8gzpw3r6ds5xpj
 pkgs: {
   opencode = let
-    version = "2.6.7";
+    version = "2.7.0";
     needsPatchelf = pkgs.stdenv.isLinux && !pkgs.stdenv.hostPlatform.isMusl;
 
     # Determine the architecture-specific file and URL
@@ -35,20 +35,20 @@ pkgs: {
     # Linux arm64-musl: nix-prefetch-url https://github.com/anomalyco/opencode/releases/download/v1.2.24/opencode-linux-arm64-musl.tar.gz
     sha256 = if pkgs.stdenv.isDarwin then
       if pkgs.stdenv.isAarch64 then
-        "sha256-2eM9yGEXhPmL/fKQpD+jzQjGw9qB4kG+pYP+CccozlE="
+        "sha256-JBuEajAIxrXKCR9Q2c7c/OvSGymNUem4PEUbsoIaBVw="
       else
-        "sha256-sT41oJGqVmCoeOxH9XJmXJVCWd5hC9y76Dd/Km7pNQw="
+        "sha256-1t5/+cLSMNHbew73vmuUxYbGv4jHGbmyw1voSbh4EGE="
     else if pkgs.stdenv.isLinux then
       if pkgs.stdenv.isAarch64 then
         if pkgs.stdenv.hostPlatform.isMusl then
-          "sha256-U5XsvGhfbq0514PI+7nL3Q+70JtkNSg+HKfLFflgdMw="  # arm64-musl
+          "sha256-8gt1R3zPUkCyYK3s5kVA6LWX95me4f98Du6PoCmBQgI="  # arm64-musl
         else
-          "sha256-DfqQ2cgLIy0Be20UQyMG5H7Ukeueme/fKowrTiYe4YQ="  # arm64
+          "sha256-Fe006/aCVqhrgIzL2Z0y6atlQYZIfAbYGZrLZi7bSYo="  # arm64
       else  # x64
         if pkgs.stdenv.hostPlatform.isMusl then
-          "sha256-GMPMWL8rgdqXItQ1569FYJ0ZSzpQTcLL9YBnhRdkUaY="  # x64-baseline-musl
+          "sha256-NuDjtatmdcN8u7UxG0bClVJuZNO/+ZhyXi3/5E81I4M="  # x64-baseline-musl
         else
-          "sha256-Uoyo8x4SYKwS46GJgidjf+xSVP0ChvC1bb50C4uochc="  # x64-baseline
+          "sha256-2jB5rQqA+ixMdRrFoU4db3h38lKcvEF6A5/lY+cXHGA="  # x64-baseline
     else throw "Unsupported platform";
 
     src = pkgs.fetchurl {
```

---

