import { writeFile } from 'node:fs/promises';
import { single, collections, sections, sectionFields, themeFields, defaultTheme, presets } from './schema.mjs';

const schema = { single, collections, sections, sectionFields, themeFields, defaultTheme, presets };
await writeFile(new URL('../assets/studio/schema.json', import.meta.url), JSON.stringify(schema, null, 2) + '\n');
