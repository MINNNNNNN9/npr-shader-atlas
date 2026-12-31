const INCLUDE_PATTERN = /^[ \t]*#include\s+"([^"]+)"[ \t]*$/gm;

/**
 * Resolves #include "..." directives recursively using a caller-provided loader.
 * Works identically in browser (fetch) and Node.js (fs.readFile) for CI validation.
 */
export async function composeShaderSource(entryPath, loadSource, stack = []) {
  if (stack.includes(entryPath)) {
    throw new Error(`Circular #include detected: ${[...stack, entryPath].join(' -> ')}`);
  }

  const rawSource = await loadSource(entryPath);
  const nextStack = [...stack, entryPath];
  const matches = [...rawSource.matchAll(INCLUDE_PATTERN)];

  if (matches.length === 0) {
    return rawSource;
  }

  const resolvedIncludes = await Promise.all(
    matches.map((match) => composeShaderSource(match[1], loadSource, nextStack))
  );

  let output = '';
  let lastIndex = 0;

  for (let i = 0; i < matches.length; i++) {
    const match = matches[i];
    const includePath = match[1];
    const start = match.index;
    output += rawSource.slice(lastIndex, start);
    output += `// --- begin include: ${includePath} ---\n${resolvedIncludes[i].trimEnd()}\n// --- end include: ${includePath} ---`;
    lastIndex = start + match[0].length;
  }

  output += rawSource.slice(lastIndex);
  return output;
}

export function createBrowserShaderLoader(baseUrl = './shaders/') {
  const cache = new Map();
  return function loadShader(relPath) {
    if (cache.has(relPath)) return cache.get(relPath);
    const pending = fetch(`${baseUrl}${relPath}`)
      .then((res) => {
        if (!res.ok) {
          throw new Error(`Failed to fetch shader chunk "${relPath}" (HTTP ${res.status})`);
        }
        return res.text();
      })
      .catch((err) => {
        cache.delete(relPath);
        throw err;
      });
    cache.set(relPath, pending);
    return pending;
  };
}
