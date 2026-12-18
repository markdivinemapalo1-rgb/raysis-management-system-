const fs = require("fs");
const path = require("path");
const { execFileSync } = require("child_process");
// Desktop icon assets are generated from the official Raysis logo during CI.
const sharp = require("sharp");
const pngToIco = require("png-to-ico");

async function main() {
  const platform = process.argv[2];
  const root = path.resolve(__dirname, "..");
  const source = path.join(root, "raysis-logo.jpeg");
  const out = path.join(root, "build", "icons");
  fs.mkdirSync(out, { recursive: true });

  if (!fs.existsSync(source)) throw new Error("Raysis logo not found: " + source);

  const master = await sharp(source).rotate().resize(1024, 1024, {
    fit: "contain",
    background: { r: 255, g: 255, b: 255, alpha: 1 }
  }).png().toBuffer();

  if (platform === "win") {
    const sizes = [16, 24, 32, 48, 64, 128, 256];
    const buffers = await Promise.all(sizes.map(size =>
      sharp(master).resize(size, size).png().toBuffer()
    ));
    fs.writeFileSync(path.join(out, "raysis.ico"), await pngToIco(buffers));
  } else if (platform === "mac") {
    const setDir = path.join(out, "raysis.iconset");
    fs.mkdirSync(setDir, { recursive: true });
    const sizes = [
      ["16",16],["16@2x",32],["32",32],["32@2x",64],
      ["128",128],["128@2x",256],["256",256],["256@2x",512],
      ["512",512],["512@2x",1024]
    ];
    for (const [label, size] of sizes) {
      const filename = "icon_" + label + ".png";
      const png = await sharp(master).resize(size, size).png().toBuffer();
      fs.writeFileSync(path.join(setDir, filename), png);
    }
    execFileSync("iconutil", ["-c", "icns", setDir, "-o", path.join(out, "raysis.icns")]);
  } else {
    throw new Error("Specify win or mac");
  }
}
main().catch(error => { console.error(error); process.exit(1); });

// Release packaging includes direct .exe and .dmg downloads for end users.
