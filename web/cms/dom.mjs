export function el(tag, attributes = {}, ...children) {
  const node = document.createElement(tag);
  for (const [key, value] of Object.entries(attributes)) {
    if (value === undefined || value === null || value === false) continue;
    if (key.startsWith('on')) node.addEventListener(key.slice(2), value);
    else if (value === true) node.setAttribute(key, '');
    else node.setAttribute(key, value);
  }
  for (const child of children.flat(Infinity)) {
    if (child !== undefined && child !== null && child !== false) node.append(child);
  }
  return node;
}

export function button(label, action, style = '', options = {}) {
  return el('button', { type: 'button', class: `button ${style}`, onclick: action, ...options }, label);
}

export function anchor(label, href, style = '') {
  return el('a', { class: `button ${style}`, href, target: '_blank', rel: 'noopener noreferrer' }, label);
}

export const panel = (...children) => el('section', { class: 'panel stack' }, ...children);
export const muted = value => el('p', { class: 'muted' }, value);
export const bar = (...children) => el('div', { class: 'bar' }, ...children);
export const timestamp = value => value ? new Date(value).toLocaleString() : 'Unavailable';
