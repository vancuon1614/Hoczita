// Run from the repo root: node scripts/optimize_game_images.cjs <sharp-module-directory> <temporary-output-directory>
// Upload the generated optimized-v1 directory to ss:///game-assets (the CLI appends its directory name).
// Keep question thumbnails remote; only the tiny game_icon_*.webp files belong in the app bundle.
const fs = require('node:fs/promises');
const path = require('node:path');
const sharp = require(require.resolve('sharp', { paths: [process.argv[2]] }));

async function main() {
  const uploadDirectory = process.argv[3];
  if (!uploadDirectory) throw new Error('Provide the sharp module directory and upload directory.');
  const source = JSON.parse(await fs.readFile('assets/data/vocab_config.json', 'utf8'));
  const manifest = {};
  const icons = [
    'store_mini_games.gif', 'flashcard.gif', 'memorymatch.gif', 'pictureguess.gif',
    'crossword.gif', 'wordscramble.webp', 'magic_word.gif', 'mathcount.gif',
    'thembotvuinhon.gif', 'sosanhtraiphai.gif', 'number.webp', 'sudoku.webp',
    'Multiplication.webp',
  ];
  let iconBytes = 0;
  for (const name of icons) {
    const output = path.join('ImageFolder', 'game_icon_' + path.parse(name).name + '.webp');
    await sharp(path.join('docs/cloud_assets_backup', name), { animated: false })
      .resize(128, 128, { fit: 'inside', withoutEnlargement: true })
      .webp({ quality: 78 }).toFile(output);
    iconBytes += (await fs.stat(output)).size;
  }
  const bubbleInfo = await sharp('ImageFolder/bubble.gif').metadata();
  await sharp('ImageFolder/bubble.gif', {
    page: Math.floor((bubbleInfo.pages ?? 1) / 2),
    pages: 1,
  })
    .resize(128, 128, { fit: 'inside', withoutEnlargement: true })
    .webp({ quality: 78 }).toFile('ImageFolder/game_icon_bubble.webp');

  let originalBytes = 0;
  let optimizedBytes = 0;
  const words = source.words;
  for (let index = 0; index < words.length; index += 3) {
    await Promise.all(words.slice(index, index + 3).map(async (word) => {
      const url = word.image_url;
      if (!url) return;
      let response = await fetch(url, { signal: AbortSignal.timeout(30000) });
      if (!response.ok) {
        const alternate = new URL(url);
        const parts = alternate.pathname.split('/');
        parts[parts.length - 1] = parts.at(-1).toLowerCase();
        alternate.pathname = parts.join('/');
        response = await fetch(alternate, { signal: AbortSignal.timeout(30000) });
      }
      if (!response.ok) throw new Error(url + ' returned ' + response.status);
      const bytes = Buffer.from(await response.arrayBuffer());
      const sourcePath = new URL(url).pathname.split('/game-assets/')[1];
      const relative = 'optimized-v1/' + decodeURIComponent(sourcePath).replace(/\.[^.]+$/, '.webp');
      const output = path.join(uploadDirectory, relative);
      await fs.mkdir(path.dirname(output), { recursive: true });
      await sharp(bytes, { animated: false })
        .resize(480, 480, { fit: 'inside', withoutEnlargement: true })
        .webp({ quality: 75 }).toFile(output);
      const optimizedUrl = url.split('/game-assets/')[0] + '/game-assets/' +
        relative.split('/').map(encodeURIComponent).join('/');
      manifest[url] = optimizedUrl;
      originalBytes += bytes.length;
      optimizedBytes += (await fs.stat(output)).size;
    }));
    process.stdout.write(Math.min(index + 3, words.length) + '/' + words.length + '\n');
  }
  await fs.writeFile('assets/data/game_image_manifest.json', JSON.stringify(manifest, null, 2) + '\n');
  process.stdout.write(JSON.stringify({ images: Object.keys(manifest).length, iconBytes, originalBytes, optimizedBytes }) + '\n');
}

main().catch((error) => { console.error(error.message); process.exitCode = 1; });
