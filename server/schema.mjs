export const field = (key, label, type = 'text', options = []) => ({ key, label, type, options });
const [text, long, lines, link, image, pdf, toggle] = ['text', 'long', 'lines', 'link', 'image', 'pdf', 'toggle'];
const f = field;
export const sections = {
  hero: 'Hero', about: 'About Me', experience: 'Experience', projects: 'Projects',
  skills: 'Skills', education: 'Education', certifications: 'Certifications',
  achievements: 'Achievements', services: 'Services', contact: 'Contact', footer: 'Footer',
};
export const single = {
  profile: [f('name', 'Name'), f('brand', 'Navigation wordmark'), f('titles', 'Professional titles', lines),
    f('photo', 'Profile photo', image), f('resume', 'Resume PDF', pdf)],
  hero: [f('greeting', 'Greeting'), f('description', 'Introduction', long),
    f('resumeLabel', 'Resume button'), f('contactLabel', 'Contact button')],
  about: [f('intro', 'Summary heading'), f('bio', 'Biography', long)],
  contact: [f('email', 'Email', 'email'), f('phone', 'Phone'), f('location', 'Location'),
    f('form', 'Accept enquiries', toggle)],
  footer: [f('message', 'Footer message'), f('copyright', 'Copyright'), f('resumeLabel', 'Resume link')],
  seo: [f('title', 'Page title'), f('description', 'Meta description', long), f('ogTitle', 'Sharing title'),
    f('ogDescription', 'Sharing description', long), f('ogImage', 'Sharing image', image),
    f('favicon', 'Favicon', image), f('card', 'Social card', 'select', ['summary', 'summary_large_image']),
    f('index', 'Allow search indexing', toggle)],
};
const info = [f('title', 'Title'), f('subtitle', 'Organization or subtitle'), f('date', 'Date'),
  f('description', 'Description', long), f('url', 'External link', link)];
export const collections = {
  stats: [f('value', 'Value'), f('label', 'Label')],
  skillCategories: [f('name', 'Category name')],
  skills: [f('name', 'Skill'), f('category', 'Category', 'category')],
  experience: [f('role', 'Role'), f('company', 'Company'), f('duration', 'Dates'),
    f('projects', 'Projects', lines), f('achievements', 'Achievements', lines), f('responsibilities', 'Responsibilities', lines)],
  projects: [f('title', 'Title'), f('description', 'Description', long), f('technologies', 'Technologies', lines),
    f('features', 'Features', lines), f('screenshots', 'Screenshots', 'images'),
    f('demo', 'Live demo', link), f('github', 'Source code', link), f('featured', 'Featured project', toggle)],
  education: info, certifications: [...info, f('certificate', 'Certificate image or PDF', 'document')],
  achievements: info, services: info, socials: [f('label', 'Link label'), f('url', 'URL', link)],
  navigation: [f('label', 'Menu label'), f('target', 'Section', 'select', ['', ...Object.keys(sections)]),
    f('url', 'External URL', link)],
};
export const sectionFields = [f('title', 'Heading'), f('description', 'Description', long),
  f('layout', 'Layout', 'select', ['default', 'wide', 'compact', 'centered'])];
export const themeFields = [
  f('mode', 'Appearance', 'select', ['dark', 'light', 'system']),
  ...Object.entries({ primary: 'Primary', secondary: 'Secondary', accent: 'Accent', background: 'Dark background',
    surface: 'Dark surface', card: 'Dark card', heading: 'Dark-mode headings', text: 'Dark-mode text',
    lightBackground: 'Light background', lightSurface: 'Light surface', lightCard: 'Light card',
    lightHeading: 'Light-mode headings', lightText: 'Light-mode text', glowStart: 'Gradient start',
    glowEnd: 'Gradient end' }).map(([key, label]) => f(key, label, 'color')),
  f('font', 'Font family', 'select', ['original', 'Inter', 'Space Grotesk', 'Georgia', 'Courier New', 'System']),
  f('fontScale', 'Base font size (%)', 'number', [80, 130]),
  f('headingScale', 'Heading size (%)', 'number', [70, 140]),
  f('headingWeight', 'Heading weight', 'select', ['400', '500', '600', '700', '800']),
  f('bodyWeight', 'Paragraph weight', 'select', ['300', '400', '500', '600']),
  f('lineHeight', 'Paragraph line height (%)', 'number', [120, 220]),
  f('button', 'Button style', 'select', ['gradient', 'solid', 'outline']),
  f('radius', 'Corner radius (px)', 'number', [0, 48]),
  f('shadow', 'Card shadows', toggle), f('spacing', 'Section spacing (px)', 'number', [24, 140]),
  f('shadowIntensity', 'Shadow intensity (%)', 'number', [0, 100]),
  f('cardStyle', 'Card treatment', 'select', ['glass', 'outlined', 'solid']),
  f('navbar', 'Navigation style', 'select', ['glass', 'solid', 'minimal']),
  f('navPosition', 'Navigation position', 'select', ['top', 'sidebar']),
  f('hero', 'Hero layout', 'select', ['original', 'centered', 'split', 'full width']),
  f('siteLayout', 'Portfolio layout', 'select', ['bento', 'classic', 'sidebar']),
  f('projectLayout', 'Projects display', 'select', ['bento', 'grid', 'list']),
  f('experienceLayout', 'Experience display', 'select', ['timeline', 'cards']),
  f('skillsLayout', 'Skills display', 'select', ['categorized', 'grid']),
  f('mobileColumns', 'Mobile project columns', 'number', [1, 2]),
  f('tabletColumns', 'Tablet project columns', 'number', [1, 3]),
  f('desktopColumns', 'Desktop project columns', 'number', [1, 4]),
  f('gradient', 'Background glow', toggle),
  f('pattern', 'Background pattern', 'select', ['none', 'grid', 'dots']),
  f('animations', 'Animations', toggle),
  f('duration', 'Transition duration (ms)', 'number', [100, 1000]), f('logo', 'Website logo', image),
];
export const defaultTheme = {
  mode: 'dark', primary: '#a9a2ff', secondary: '#8bdbff', accent: '#e6b5ff', background: '#0b0f20',
  surface: '#131a2e', card: '#192139', heading: '#f7f7ff', text: '#b7bed7',
  lightBackground: '#f5f8ff', lightSurface: '#e9effa', lightCard: '#ffffff', lightHeading: '#142139', lightText: '#384963',
  font: 'original', fontScale: 100, headingScale: 100, headingWeight: '700', bodyWeight: '400', lineHeight: 160,
  button: 'solid', radius: 24, shadow: true, shadowIntensity: 32, spacing: 76, cardStyle: 'glass',
  navbar: 'glass', navPosition: 'top', hero: 'split', siteLayout: 'bento',
  projectLayout: 'bento', experienceLayout: 'timeline', skillsLayout: 'categorized',
  glowStart: '#4942a3', glowEnd: '#58337b', pattern: 'grid',
  mobileColumns: 1, tabletColumns: 2, desktopColumns: 3, gradient: true, animations: true, duration: 300, logo: '',
};
export const presets = {
  'Minimal Professional': { mode: 'light', font: 'Inter', primary: '#1748ba', secondary: '#22518f', accent: '#4963a3',
    lightBackground: '#fafbfe', lightSurface: '#eef2fa', lightCard: '#ffffff', lightHeading: '#101a30', lightText: '#42506a',
    radius: 12, spacing: 92, cardStyle: 'outlined', shadow: false, navbar: 'minimal',
    gradient: false, pattern: 'none', hero: 'centered', siteLayout: 'classic', projectLayout: 'list', skillsLayout: 'grid' },
  'Luxury Dark': { font: 'Georgia', primary: '#e6c687', secondary: '#d1b69a', accent: '#f2d6a7',
    background: '#11100e', surface: '#191714', card: '#221e19', heading: '#fbf4e8', text: '#d0c6b8',
    glowStart: '#57462b', glowEnd: '#3c2b1d', radius: 10, spacing: 108, shadowIntensity: 54,
    cardStyle: 'outlined', button: 'outline', navbar: 'minimal', hero: 'centered', pattern: 'none',
    siteLayout: 'classic', projectLayout: 'grid' },
  'Modern Bento': {},
  'Developer Studio': { font: 'Courier New', primary: '#87e9af', secondary: '#9fdeeb', accent: '#d3ef8c',
    background: '#080f13', surface: '#101c22', card: '#13242a', heading: '#ecfff2', text: '#acc9be',
    glowStart: '#194938', glowEnd: '#12404b', radius: 8, spacing: 62, shadow: false, cardStyle: 'outlined',
    navbar: 'solid', navPosition: 'sidebar', siteLayout: 'sidebar', projectLayout: 'list', pattern: 'dots' },
  'Creative Gradient': { font: 'Space Grotesk', primary: '#d4b4ff', secondary: '#89d6ff', accent: '#ffb9e2',
    background: '#15102c', card: '#251a48', surface: '#1d153a', heading: '#fcf6ff', text: '#d5c8ed',
    glowStart: '#7543d9', glowEnd: '#1e68a6', radius: 32, spacing: 90, button: 'gradient', hero: 'full width', pattern: 'dots' },
  'Corporate Professional': { mode: 'light', font: 'System', primary: '#123e61', secondary: '#006770', accent: '#1c688b',
    lightBackground: '#f0f5fa', lightSurface: '#e5eef6', lightCard: '#ffffff', lightHeading: '#152b40', lightText: '#3b526b',
    radius: 16, spacing: 68, cardStyle: 'solid', shadowIntensity: 18, navbar: 'solid', gradient: false,
    pattern: 'none', siteLayout: 'classic', projectLayout: 'grid', experienceLayout: 'cards' },
};

const addedThemeFields = ['shadowIntensity', 'cardStyle', 'navPosition', 'siteLayout', 'projectLayout',
  'experienceLayout', 'skillsLayout', 'glowStart', 'glowEnd', 'pattern'];

export function normalizeTheme(theme) {
  return { ...Object.fromEntries(addedThemeFields.map(key => [key, defaultTheme[key]])), ...theme };
}

export function normalizeContent(content) {
  return { ...content, theme: normalizeTheme(content.theme),
    savedThemes: (content.savedThemes ?? []).map(item => ({ ...item, theme: normalizeTheme(item.theme) })) };
}

export const idPattern = '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}';
export const mediaPattern = new RegExp(`^/media/(${idPattern})$`);
export const emailPattern = /^[^\s@<>]+@[^\s@<>]+\.[^\s@<>]+$/;

export function emptyValue({ type, options }) {
  if (type === 'toggle') return false;
  if (['lines', 'images'].includes(type)) return [];
  if (['number', 'select'].includes(type)) return options[0];
  return '';
}

function invalid(label) {
  throw new Error(`Check the value for ${label}.`);
}

function validateField(value, descriptor) {
  const { type, options, label } = descriptor;
  if (type === 'toggle') return typeof value === 'boolean' ? value : invalid(label);
  if (type === 'number') return Number.isInteger(value) && value >= options[0] && value <= options[1] ? value : invalid(label);
  if (type === 'select') return options.includes(value) ? value : invalid(label);
  if (['lines', 'images'].includes(type)) {
    if (!Array.isArray(value) || value.length > (type === 'images' ? 12 : 50)) invalid(label);
    return value.map(item => validateField(item, { label, type: type === 'images' ? 'image' : 'text' })).filter(Boolean);
  }
  if (typeof value !== 'string' || value.length > (type === 'long' ? 10000 : 500) || /[\u0000-\u0008\u000b\u000c\u000e-\u001f\u007f]/.test(value)) invalid(label);
  value = value.trim();
  if (type === 'color' && !/^#[\da-f]{6}$/i.test(value)) invalid(label);
  if (value && type === 'email' && !emailPattern.test(value)) invalid(label);
  if (value && ['image', 'pdf', 'document'].includes(type) && !mediaPattern.test(value)) invalid(label);
  if (value && type === 'link') {
    try {
      const url = new URL(value);
      if (url.protocol !== 'https:' || url.username || url.password) invalid(label);
      return url.href;
    } catch {
      invalid(label);
    }
  }
  return value;
}

function record(input, fields) {
  return Object.fromEntries(fields.map(descriptor => [
    descriptor.key, validateField(input?.[descriptor.key], descriptor),
  ]));
}

export function validateContent(input) {
  if (!input || input.schemaVersion !== 1) invalid('content format');
  const output = { schemaVersion: 1 };
  for (const [key, descriptors] of Object.entries(single)) output[key] = record(input[key], descriptors);
  output.theme = record(normalizeTheme(input.theme), themeFields);
  const savedThemes = input.savedThemes ?? [];
  if (!Array.isArray(savedThemes) || savedThemes.length > 20) invalid('saved themes');
  const themeNames = new Set();
  output.savedThemes = savedThemes.map(item => {
    const name = validateField(item?.name, f('name', 'Theme name'));
    if (!name || name.length > 70 || themeNames.has(name)) invalid('theme name');
    themeNames.add(name);
    return { name, theme: record(normalizeTheme(item.theme), themeFields) };
  });
  if (!output.profile.name || !output.seo.title) invalid('name and page title');
  if (!Array.isArray(input.sections) || input.sections.length !== Object.keys(sections).length) invalid('sections');
  const layouts = ['default', 'wide', 'compact', 'centered'];
  output.sections = input.sections.map(item => {
    if (!Object.hasOwn(sections, item?.id) || typeof item.visible !== 'boolean') invalid('section');
    return { id: item.id, visible: item.visible, ...record(item, sectionFields),
      ...Object.fromEntries(['mobile', 'tablet', 'desktop'].map(key => [
        key, validateField(item[key], f(key, key, 'select', layouts)),
      ])) };
  });
  if (new Set(output.sections.map(item => item.id)).size !== output.sections.length) invalid('duplicate sections');
  for (const [key, descriptors] of Object.entries(collections)) {
    if (!Array.isArray(input[key]) || input[key].length > 100) invalid(key);
    const ids = new Set();
    output[key] = input[key].map(item => {
      if (!new RegExp(`^${idPattern}$`).test(item?.id) || ids.has(item.id) || typeof item.visible !== 'boolean') invalid(key);
      ids.add(item.id);
      const result = { id: item.id, visible: item.visible, ...record(item, descriptors) };
      if (!result[descriptors[0].key]) invalid(descriptors[0].label);
      return result;
    });
  }
  const categories = new Set(output.skillCategories.map(item => item.id));
  if (output.skills.some(item => item.category && !categories.has(item.category))) invalid('skill category');
  if (output.socials.some(item => !item.url)) invalid('social URL');
  if (output.navigation.some(item => Boolean(item.target) === Boolean(item.url))) invalid('navigation destination');
  return output;
}

export function mediaReferences(content) {
  const refs = new Map();
  function read(item, fields) {
    for (const { key, type } of fields) {
      if (!['image', 'images', 'document', 'pdf'].includes(type)) continue;
      for (const url of (type === 'images' ? item[key] : [item[key]])) {
        if (!url) continue;
        const id = mediaPattern.exec(url)[1];
        if (!refs.has(id)) refs.set(id, new Set());
        refs.get(id).add(type === 'images' ? 'image' : type);
      }
    }
  }
  for (const [key, fields] of Object.entries(single)) read(content[key], fields);
  read(content.theme, themeFields);
  for (const preset of content.savedThemes ?? []) read(preset.theme, themeFields);
  for (const [key, fields] of Object.entries(collections)) for (const item of content[key]) read(item, fields);
  return refs;
}

export function publicContent(source) {
  const content = normalizeContent(source);
  const active = new Set(content.sections.filter(section => section.visible).map(section => section.id));
  const { savedThemes, ...output } = content;
  const dependencies = { stats: 'about', skillCategories: 'skills', socials: 'footer' };
  for (const key of Object.keys(collections)) {
    const section = dependencies[key] ?? key;
    const show = key === 'navigation' || active.has(section);
    output[key] = show ? content[key].filter(item => item.visible &&
      (key !== 'navigation' || !item.target || active.has(item.target))) : [];
  }
  const visibleCategories = new Set(output.skillCategories.map(item => item.id));
  const configuredCategories = new Set(content.skillCategories.map(item => item.id));
  output.skills = output.skills.filter(item => !configuredCategories.has(item.category) || visibleCategories.has(item.category));
  for (const key of ['hero', 'about', 'contact', 'footer']) {
    if (!active.has(key)) output[key] = Object.fromEntries(single[key].map(descriptor => [descriptor.key, emptyValue(descriptor)]));
  }
  if (!active.has('hero') && !active.has('footer')) output.profile = { ...output.profile, resume: '' };
  if (!active.has('hero')) output.profile = { ...output.profile, photo: '', titles: [] };
  return output;
}
