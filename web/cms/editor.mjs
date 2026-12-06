import { button, bar, el, muted } from './dom.mjs';
import { emptyValue } from './schema.mjs';

const accepted = {
  image: ['image/png', 'image/jpeg', 'image/webp', 'image/gif', 'image/x-icon', '.ico'],
  pdf: ['application/pdf'],
};
accepted.document = [...accepted.image, ...accepted.pdf];
accepted.images = accepted.image;

export function fieldInput(descriptor, record, context) {
  const { key, label, type, options } = descriptor;
  const value = record[key];
  const update = next => { record[key] = next; context.changed(); };
  if (Object.hasOwn(accepted, type)) {
    const multiple = type === 'images';
    const values = multiple ? value : value ? [value] : [];
    const allowed = new Set(accepted[type]);
    const files = context.media.filter(item => !item.deleting && allowed.has(item.mime));
    const select = el('select', { 'aria-label': `Choose existing ${label.toLowerCase()}` },
      el('option', { value: '' }, 'Choose from media library'),
      files.map(item => el('option', { value: `/media/${item.id}` }, item.name)));
    const file = el('input', { type: 'file', accept: accepted[type].join(','), 'aria-label': `Upload ${label.toLowerCase()}` });
    const choose = url => {
      update(multiple ? [...new Set([...values, url])] : url);
      context.redraw();
    };
    file.addEventListener('change', async () => {
      if (!file.files[0]) return;
      const saved = await context.upload(file.files[0]);
      if (saved) choose(`/media/${saved.id}`);
    });
    select.addEventListener('change', () => { if (select.value) choose(select.value); });
    return el('div', { class: 'field wide' }, el('span', {}, label),
      ...values.map((url, index) => bar(
        el('a', { href: url, target: '_blank', rel: 'noopener' },
          context.media.find(item => `/media/${item.id}` === url)?.name ?? `${label} ${index + 1}`),
        button('Remove', () => { update(multiple ? values.filter(item => item !== url) : ''); context.redraw(); }, 'critical',
          { 'aria-label': `Remove ${label.toLowerCase()} attachment ${index + 1}` }),
        multiple && index > 0 ? button('↑', () => {
          const ordered = [...values];
          [ordered[index - 1], ordered[index]] = [ordered[index], ordered[index - 1]];
          update(ordered);
          context.redraw();
        }, 'icon', { 'aria-label': `Move screenshot ${index + 1} up` }) : null,
      )),
      multiple && values.length >= 12 ? muted('A project can have up to 12 screenshots.') : [select, file],
    );
  }
  if (type === 'toggle') {
    return el('label', { class: 'field check' }, el('input', {
      type: 'checkbox', checked: value, onchange: event => update(event.target.checked),
    }), label);
  }
  let input;
  if (type === 'select' || type === 'category') {
    const choices = type === 'category'
      ? [['', 'Uncategorized'], ...context.categories.map(item => [item.id, item.name])]
      : options.map(option => [option, option ? (context.sectionNames[option] ?? option.replaceAll('_', ' ')) : 'None']);
    input = el('select', { onchange: event => update(event.target.value) },
      choices.map(([key, caption]) => el('option', { value: key, selected: value === key }, caption)));
  } else if (type === 'long' || type === 'lines') {
    input = el('textarea', { maxlength: type === 'long' ? 10000 : undefined,
      oninput: event => update(type === 'lines' ? event.target.value.split('\n').map(line => line.trim()).filter(Boolean) : event.target.value),
    }, type === 'lines' ? value.join('\n') : value);
  } else {
    input = el('input', {
      type: { link: 'url', number: 'number', color: 'color', email: 'email' }[type] ?? 'text',
      value, maxlength: ['text', 'link', 'email'].includes(type) ? 500 : undefined,
      min: type === 'number' ? options[0] : undefined, max: type === 'number' ? options[1] : undefined,
      oninput: event => {
        if (type !== 'number') update(event.target.value);
        else if (event.target.validity.valid && event.target.value !== '') update(Number(event.target.value));
      },
      onchange: type === 'number' ? event => {
        const next = event.target.value === '' ? value : Math.min(options[1], Math.max(options[0], Math.round(Number(event.target.value))));
        event.target.value = next;
        update(next);
      } : undefined,
    });
  }
  const caption = type === 'lines' ? `${label} (one per line)` : label;
  input.setAttribute('aria-label', caption);
  return el('label', { class: `field ${['long', 'lines'].includes(type) ? 'wide' : ''}` },
    el('span', {}, caption), input);
}

export function fields(descriptors, record, context) {
  return el('div', { class: 'fields' }, descriptors.map(field => fieldInput(field, record, context)));
}

export function collection({ title, rows, descriptors, context, section = false, onRemove, focusRecord }) {
  let grabbed = null;
  function move(source, target) {
    if (source === target || source < 0 || target < 0 || target >= rows.length) return;
    const [item] = rows.splice(source, 1);
    rows.splice(target, 0, item);
    context.changed();
    context.redraw(item.id);
  }
  const cards = rows.map((item, index) => {
    const name = section ? context.sectionNames[item.id] : item[descriptors[0].key] || 'New item';
    const summaryLabel = el('span', {}, name);
    const detail = el('details', { class: 'record', 'data-record-id': item.id,
      open: focusRecord === item.id || context.openRecords.has(item.id) },
      el('summary', {}, summaryLabel),
      bar(
        button('↑', () => move(index, index - 1), 'icon', { disabled: index === 0, 'aria-label': `Move ${name} up` }),
        button('↓', () => move(index, index + 1), 'icon', { disabled: index === rows.length - 1, 'aria-label': `Move ${name} down` }),
        fieldInput({ key: 'visible', label: 'Visible', type: 'toggle' }, item, context),
        section ? null : button('Delete', () => {
          if (!window.confirm(`Delete ${name} from the draft?`)) return;
          rows.splice(index, 1);
          onRemove?.(item);
          context.changed();
          context.redraw();
        }, 'critical'),
      ),
      fields(descriptors, item, context),
    );
    if (section) {
      detail.firstChild.prepend(el('span', {
        class: 'row-handle', draggable: true, title: 'Drag to reorder', 'aria-hidden': 'true',
        ondragstart: event => { grabbed = index; event.dataTransfer.setData('text/plain', item.id); },
        ondragend: () => { grabbed = null; },
      }, '⠿'));
      detail.addEventListener('dragover', event => {
        if (grabbed == null) return;
        event.preventDefault();
        detail.classList.add('drop-target');
      });
      detail.addEventListener('dragleave', () => detail.classList.remove('drop-target'));
      detail.addEventListener('drop', event => {
        event.preventDefault();
        detail.classList.remove('drop-target');
        if (grabbed != null) move(grabbed, index);
        grabbed = null;
      });
    } else {
      detail.querySelector('.fields input, .fields textarea')?.addEventListener('input', event => {
        summaryLabel.textContent = event.target.value || 'New item';
      });
    }
    return detail;
  });
  const add = section ? null : button('Add item', () => {
    const item = { id: crypto.randomUUID(), visible: true,
      ...Object.fromEntries(descriptors.map(descriptor => [descriptor.key, emptyValue(descriptor)])) };
    rows.push(item);
    context.changed();
    context.redraw(item.id, true);
  }, '', { disabled: rows.length >= 100, 'aria-label': `Add item in ${title}` });
  return [el('div', { class: 'bar spread' }, el('h2', {}, title), add),
    cards.length ? el('div', { class: 'stack' }, cards) : muted('No items yet.')];
}
