import { api } from './api.mjs';
import { anchor, bar, button, el, muted, panel, timestamp } from './dom.mjs';
import { collection, fields } from './editor.mjs';
import { collections, defaultTheme, field, presets, sectionFields, sections, single, themeFields } from './schema.mjs';

const app = document.querySelector('#app');
const notice = document.querySelector('#notice');
const adminTheme = localStorage.getItem('portfolio-admin-theme');
document.documentElement.dataset.theme = adminTheme ||
  (matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light');

let user;
let draft;
let revision;
let published;
let updated;
let dirty = false;
let busy = false;
let collapsed = false;
let current = 'overview';
let focusRecord;
let openRecords = new Set();
let frame;
let previewWidth = '100%';
let noticeTimer;
let previewTimer;
const lists = { media: [], versions: [], enquiries: [] };
const hasMore = { media: false, versions: false, enquiries: false };
const listErrors = {};

const groups = [
  ['Workspace', [['overview', 'Overview', '⌂'], ['theme', 'Theme settings', '◐'], ['sections', 'Sections & layout', '▤']]],
  ['Content', [['profile', 'Profile & hero', '◉'], ['about', 'About me', '≡'], ['skills', 'Skills', '✧'],
    ['experience', 'Experience', '▣'], ['projects', 'Projects', '▧'], ['education', 'Education', '◇'],
    ['certifications', 'Certifications', '◈'], ['achievements', 'Achievements', '☆'], ['services', 'Services', '⊞'],
    ['contact', 'Contact & enquiries', '✉'], ['footer', 'Footer & social links', '↗'], ['navigation', 'Navigation', '☰']]],
  ['Site', [['media', 'Media library', '▨'], ['seo', 'SEO settings', '⊙'], ['versions', 'Version history', '◷']]],
];
const pages = new Map(groups.flatMap(([, items]) => items.map(item => [item[0], item[1]])));

function report(message, error = false) {
  clearTimeout(noticeTimer);
  notice.classList.toggle('error', error);
  notice.textContent = message;
  if (!error) noticeTimer = setTimeout(() => { notice.textContent = ''; }, 5500);
}

function setBusy(value) {
  busy = value;
  for (const control of app.querySelectorAll('[data-write]')) control.disabled = value;
  const contentArea = app.querySelector('.workspace');
  if (contentArea) contentArea.inert = value;
}

function takeState(state) {
  draft = state.draft;
  revision = state.revision;
  published = state.published_id;
  updated = state.draft_updated_at;
  dirty = false;
}

async function loadList(key, append = false) {
  try {
    const rows = await api(`admin/${key}?offset=${append ? lists[key].length : 0}`);
    lists[key] = append ? [...lists[key], ...rows] : rows;
    hasMore[key] = rows.length === 50;
    delete listErrors[key];
  } catch (error) {
    listErrors[key] = error.message;
  }
}

function more(key, label = 'Load more') {
  if (listErrors[key]) return bar(muted(listErrors[key]), button('Retry', async () => {
    await loadList(key);
    render();
  }));
  if (!hasMore[key]) return null;
  return button(label, async event => {
    event.currentTarget.disabled = true;
    await loadList(key, true);
    render();
  });
}

function sendPreview() {
  if (frame?.isConnected) frame.contentWindow.postMessage({ type: 'portfolio-draft', content: draft }, location.origin);
}

window.addEventListener('message', event => {
  if (event.origin === location.origin && event.source === frame?.contentWindow && event.data === 'portfolio-ready') sendPreview();
});
window.addEventListener('beforeunload', event => {
  if (dirty) {
    event.preventDefault();
    event.returnValue = '';
  }
});

function changed() {
  dirty = true;
  const status = document.querySelector('.save-status');
  if (status) status.textContent = 'Unsaved changes';
  clearTimeout(previewTimer);
  previewTimer = setTimeout(sendPreview, 160);
}

function editContext() {
  return {
    changed, media: lists.media, categories: draft.skillCategories, sectionNames: sections, openRecords,
    upload, redraw: (id, scroll = false) => {
      focusRecord = id ?? focusRecord;
      renderContent();
      if (scroll) {
        const row = app.querySelector(`[data-record-id="${id}"]`);
        row?.scrollIntoView({ block: 'nearest' });
        row?.querySelector('.fields input')?.focus();
      }
      sendPreview();
    },
  };
}

async function upload(file) {
  if (busy) return null;
  if (file.size > 4 * 1024 * 1024) {
    report('Choose a file of 4 MiB or less.', true);
    return null;
  }
  setBusy(true);
  try {
    const saved = await api('admin/media', { method: 'POST', file });
    lists.media.unshift(saved);
    report('File uploaded.');
    return saved;
  } catch (error) {
    report(error.message, true);
    return null;
  } finally {
    setBusy(false);
  }
}

async function transition(action, version) {
  if (busy) return false;
  const confirm = {
    publish: 'Publish these changes to the public portfolio?',
    discard: 'Replace your draft with the currently published version?',
    restore: 'Publish this historical version and replace the current draft?',
  }[action];
  if (confirm && !window.confirm(confirm)) return false;
  setBusy(true);
  try {
    const next = await api('admin/content', { method: 'POST',
      data: { action, revision, version, content: ['save', 'publish'].includes(action) ? draft : undefined },
    });
    takeState(next);
    if (action === 'publish' || action === 'restore') await loadList('versions');
    render();
    report({ save: 'Draft saved.', publish: 'Portfolio published.', discard: 'Draft discarded.', restore: 'Version restored and published.' }[action]);
    return true;
  } catch (error) {
    report(error.message, true);
    if (error.status === 409) {
      const status = document.querySelector('.status-wrap');
      status?.querySelector('[data-conflict]')?.remove();
      status?.append(button('Reload draft', async () => {
        if (!window.confirm('Reload the latest draft and discard your local changes?')) return;
        try {
          takeState(await api('admin/content'));
          render();
        } catch (reloadError) {
          report(reloadError.message, true);
        }
      }, '', { 'data-conflict': true }));
    }
    return false;
  } finally {
    setBusy(false);
  }
}

function showPage(page) {
  current = page;
  focusRecord = undefined;
  openRecords = new Set();
  render();
  window.scrollTo(0, 0);
  app.querySelector('h1')?.focus();
}

function render() {
  const shell = el('div', { class: `shell ${collapsed ? 'collapsed' : ''}` });
  const nav = el('nav', { class: 'nav', 'aria-label': 'Portfolio Studio' },
    groups.map(([label, items]) => [
      el('div', { class: 'nav-label' }, el('span', {}, label)),
      items.map(([key, title, icon]) => el('button', {
        type: 'button', class: 'nav-item', title, 'aria-label': title,
        'aria-current': key === current ? 'page' : undefined, onclick: () => showPage(key),
      }, el('span', { class: 'symbol', 'aria-hidden': 'true' }, icon), el('span', { class: 'nav-text' }, title))),
    ]),
  );
  const sidebar = el('aside', { class: 'side', id: 'studio-nav' },
    el('div', { class: 'identity' }, el('span', { class: 'mark' }, 'BK'), el('span', { class: 'nav-text' }, 'Portfolio Studio'),
      button('×', () => closeSidebar(), 'icon mobile-close', { 'aria-label': 'Close sidebar' })),
    nav,
  );
  const toggle = button('☰', event => {
    if (matchMedia('(max-width: 760px)').matches) {
      const expanded = shell.classList.toggle('mobile-open');
      event.currentTarget.setAttribute('aria-expanded', expanded);
      if (expanded) nav.querySelector('button')?.focus();
    } else {
      collapsed = !collapsed;
      shell.classList.toggle('collapsed', collapsed);
      event.currentTarget.setAttribute('aria-expanded', !collapsed);
    }
  }, 'icon', { 'aria-label': 'Toggle sidebar', 'aria-controls': 'studio-nav',
    'aria-expanded': String(!matchMedia('(max-width: 760px)').matches && !collapsed) });
  function closeSidebar() {
    shell.classList.remove('mobile-open');
    toggle.setAttribute('aria-expanded', 'false');
    toggle.focus();
  }
  shell.addEventListener('keydown', event => {
    if (event.key === 'Escape' && shell.classList.contains('mobile-open')) closeSidebar();
  });
  const signOut = button('Sign out', async () => {
    if (dirty && !window.confirm('Sign out and discard unsaved changes?')) return;
    setBusy(true);
    try {
      await api('auth/logout', { method: 'POST' });
      dirty = false;
      location.replace('/admin/login');
    } catch (error) {
      report(error.message, true);
    } finally {
      setBusy(false);
    }
  });
  const top = el('header', { class: 'top' },
    el('div', { class: 'bar status-wrap' }, toggle, el('span', { class: 'save-status' },
      dirty ? 'Unsaved changes' : `Draft saved ${timestamp(updated)}`)),
    bar(
      button(document.documentElement.dataset.theme === 'dark' ? '☀' : '◐', event => {
        const next = document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark';
        localStorage.setItem('portfolio-admin-theme', next);
        document.documentElement.dataset.theme = next;
        event.currentTarget.textContent = next === 'dark' ? '☀' : '◐';
      }, 'icon', { 'aria-label': 'Toggle dashboard appearance' }),
      button('Save draft', () => transition('save'), '', { 'data-write': true }),
      button('Publish', () => transition('publish'), 'primary', { 'data-write': true }),
      signOut,
    ),
  );
  shell.append(sidebar, el('div', {}, top, el('main', { class: 'workspace', id: 'workspace' })));
  app.replaceChildren(shell);
  renderContent();
}

function preview() {
  frame = el('iframe', { class: 'preview-frame', src: '/admin/preview', width: previewWidth,
    title: 'Live portfolio draft preview', onload: sendPreview });
  const sizes = el('select', { 'aria-label': 'Preview viewport', onchange: event => {
    previewWidth = event.target.value;
    frame.width = previewWidth;
  } }, [['100%', 'Fit panel'], ['390', 'Mobile'], ['768', 'Tablet'], ['1280', 'Desktop']]
    .map(([value, label]) => el('option', { value, selected: value === previewWidth }, label)));
  return el('section', { class: 'panel preview-box' },
    el('div', { class: 'bar spread' }, el('h2', {}, 'Live preview'), sizes, anchor('Open saved preview', '/admin/preview')),
    el('div', { class: 'preview-wrap' }, frame),
  );
}

function editCollection(key, title, context) {
  return panel(collection({ title, rows: draft[key], descriptors: collections[key], context, focusRecord,
    onRemove: key === 'skillCategories' ? item => {
      for (const skill of draft.skills) if (skill.category === item.id) skill.category = '';
    } : undefined,
  }));
}

function overview() {
  const counts = [
    ['Projects in draft', draft.projects.length], ['Skills in draft', draft.skills.length],
    ['Visible sections', draft.sections.filter(item => item.visible).length],
    ['Unread enquiries on this page', lists.enquiries.filter(item => !item.read).length],
  ];
  return el('div', { class: 'stack' },
    el('div', { class: 'metrics' }, counts.map(([label, value]) =>
      el('div', { class: 'metric' }, muted(label), el('strong', {}, String(value))))),
    el('div', { class: 'two' },
      el('div', { class: 'stack' },
        panel(el('h2', {}, 'Quick actions'), bar(
          button('Edit projects', () => showPage('projects'), 'primary'),
          button('Customize theme', () => showPage('theme')),
          button('Upload media', () => showPage('media')),
          anchor('Open public portfolio', '/'),
        )),
        panel(el('h2', {}, 'Recent publishing activity'),
          lists.versions.length ? el('ul', { class: 'activity' }, lists.versions.slice(0, 5).map(version =>
            el('li', {}, el('strong', {}, versionLabel(version)), muted(timestamp(version.created_at))))) : muted(listErrors.versions || 'No publishing activity yet.'),
          button('View version history', () => showPage('versions')),
        ),
      ),
      preview(),
    ),
  );
}

function versionLabel(version) {
  return `Version ${version.id} · ${{ migration: 'Initial migration', publish: 'Published', restore: 'Restored' }[version.reason]}`;
}

function historyPanel() {
  return panel(
    el('div', { class: 'bar spread' }, el('h2', {}, 'Published versions'),
      button('Discard draft', () => transition('discard'), 'critical', { 'data-write': true })),
    ...lists.versions.map(version => el('div', { class: 'record bar spread' },
      el('div', {}, el('strong', {}, versionLabel(version)), muted(timestamp(version.created_at)),
        version.restored_from ? muted(`Restored from version ${version.restored_from}`) : null),
      version.id === published ? muted('Currently published') : button('Restore and publish', () => transition('restore', version.id)),
    )),
    !lists.versions.length && !listErrors.versions ? muted('No versions yet.') : null,
    more('versions'),
  );
}

function mediaPanel() {
  const picker = el('input', { type: 'file', accept: 'image/png,image/jpeg,image/gif,image/webp,.ico,application/pdf',
    onchange: async event => {
      if (event.target.files[0] && await upload(event.target.files[0])) renderContent();
    },
  });
  return panel(el('h2', {}, 'Uploads'),
    el('label', { class: 'field' }, el('span', {}, 'Upload an image or PDF'), picker),
    muted('Each file can be up to 4 MiB. Replace attachments in the content section where they are used.'),
    lists.media.length ? el('div', { class: 'media-list' }, lists.media.map(file => el('article', { class: 'record media-card stack' },
      file.mime.startsWith('image/') && !file.deleting ? el('img', { src: `/media/${file.id}`, alt: file.name, loading: 'lazy' }) : null,
      el('strong', {}, file.name),
      muted(`${(file.size / 1024).toFixed(1)} KiB · ${file.mime}`),
      bar(file.deleting ? null : anchor('Open', `/media/${file.id}`), button(file.deleting ? 'Retry delete' : 'Delete', async event => {
        if (!window.confirm(`Delete ${file.name} from the media library?`)) return;
        event.currentTarget.disabled = true;
        try {
          await api(`admin/media/${file.id}`, { method: 'DELETE' });
          lists.media = lists.media.filter(item => item.id !== file.id);
          renderContent();
          report('File deleted.');
        } catch (error) {
          report(error.message, true);
          await loadList('media');
          renderContent();
        }
      }, 'critical')),
    ))) : !listErrors.media ? muted('No media uploaded yet.') : null,
    more('media'),
  );
}

function inbox() {
  return panel(el('h2', {}, 'Enquiries'), ...lists.enquiries.map(item => {
    async function edit(method) {
      if (method === 'DELETE' && !window.confirm('Permanently delete this enquiry?')) return;
      setBusy(true);
      try {
        await api(`admin/enquiries/${item.id}`, { method, data: method === 'PATCH' ? { read: !item.read } : undefined });
        if (method === 'DELETE') lists.enquiries = lists.enquiries.filter(row => row.id !== item.id);
        else item.read = !item.read;
        renderContent();
        report(method === 'DELETE' ? 'Enquiry deleted.' : 'Enquiry updated.');
      } catch (error) {
        report(error.message, true);
      } finally {
        setBusy(false);
      }
    }
    return el('article', { class: 'record' },
      el('div', { class: 'bar spread' }, el('strong', {}, item.name), muted(`${item.read ? 'Read' : 'Unread'} · ${timestamp(item.created_at)}`)),
      el('a', { href: `mailto:${encodeURIComponent(item.email).replace('%40', '@')}` }, item.email),
      el('p', { class: 'message' }, item.message),
      bar(button(item.read ? 'Mark unread' : 'Mark read', () => edit('PATCH')), button('Delete', () => edit('DELETE'), 'critical')),
    );
  }), !lists.enquiries.length && !listErrors.enquiries ? muted('No enquiries yet.') : null, more('enquiries'));
}

function renderContent() {
  const main = document.querySelector('#workspace');
  if (!main) return;
  if (main.childElementCount) {
    openRecords = new Set([...main.querySelectorAll('details[open][data-record-id]')]
      .map(detail => detail.dataset.recordId));
  }
  frame = null;
  const context = editContext();
  const forms = (key, title) => panel(el('h2', {}, title), fields(single[key], draft[key], context));
  let content;
  switch (current) {
    case 'overview': content = overview(); break;
    case 'profile': content = [forms('profile', 'Profile'), forms('hero', 'Hero')]; break;
    case 'about': content = [forms('about', 'Biography'), editCollection('stats', 'Statistics', context)]; break;
    case 'skills': content = [editCollection('skillCategories', 'Categories', context), editCollection('skills', 'Technical skills', context)]; break;
    case 'contact': content = [forms('contact', 'Contact details'), inbox()]; break;
    case 'footer': content = [forms('footer', 'Footer content'), editCollection('socials', 'Social links', context)]; break;
    case 'seo': content = forms('seo', 'Search and sharing'); break;
    case 'versions': content = historyPanel(); break;
    case 'media': content = mediaPanel(); break;
    case 'sections': {
      const choices = ['default', 'wide', 'compact', 'centered'];
      const descriptors = [...sectionFields, ...['mobile', 'tablet', 'desktop'].map(device =>
        field(device, `${device[0].toUpperCase() + device.slice(1)} layout`, 'select', choices))];
      content = panel(collection({ title: 'Section order and visibility', rows: draft.sections, descriptors, context, section: true, focusRecord }));
      break;
    }
    case 'theme': {
      const select = el('select', { 'aria-label': 'Theme preset', onchange: event => {
        if (!event.target.value) return;
        draft.theme = { ...defaultTheme, ...presets[event.target.value] };
        changed();
        renderContent();
      } }, el('option', { value: '' }, 'Choose a preset'), Object.keys(presets).map(name => el('option', { value: name }, name)));
      const saved = draft.savedThemes ??= [];
      const themeName = el('input', { maxlength: 70, placeholder: 'Theme name', 'aria-label': 'Theme name' });
      const saveTheme = button('Save custom theme', () => {
        const name = themeName.value.trim();
        if (!name) {
          themeName.focus();
          return;
        }
        const index = saved.findIndex(item => item.name === name);
        if (index < 0 && saved.length >= 20) {
          report('You can save up to 20 custom themes.', true);
          return;
        }
        if (index >= 0 && !window.confirm(`Replace the saved theme ${name}?`)) return;
        const entry = { name, theme: { ...draft.theme } };
        if (index >= 0) saved[index] = entry;
        else saved.push(entry);
        changed();
        renderContent();
      });
      content = el('div', { class: 'two' },
        panel(el('div', { class: 'bar spread' }, el('h2', {}, 'Appearance')),
          bar(select, button('Reset to default', () => {
            draft.theme = { ...defaultTheme };
            changed();
            renderContent();
          })),
          fields(themeFields, draft.theme, context),
          el('h2', {}, 'Custom themes'),
          bar(el('label', { class: 'field' }, themeName), saveTheme),
          ...saved.map((item, index) => el('div', { class: 'record bar spread' },
            el('strong', {}, item.name), bar(button('Apply', () => {
              draft.theme = { ...item.theme };
              changed();
              renderContent();
            }, '', { 'aria-label': `Apply ${item.name}` }), button('Delete', () => {
              if (!window.confirm(`Delete the saved theme ${item.name}?`)) return;
              saved.splice(index, 1);
              changed();
              renderContent();
            }, 'critical', { 'aria-label': `Delete ${item.name}` })),
          )),
        ), preview());
      break;
    }
    default: content = editCollection(current, pages.get(current), context);
  }
  main.replaceChildren(
    el('div', { class: 'page-header' }, el('h1', { tabindex: '-1' }, pages.get(current)),
      current === 'overview' ? muted(`Signed in as ${user.email}`) : null),
    el('div', { class: 'stack' }, content),
  );
  focusRecord = undefined;
}

function authScreen(mode) {
  const reset = mode === 'reset';
  const forgot = mode === 'forgot';
  let token = '';
  if (reset) {
    token = new URL(location.href).searchParams.get('token_hash') ?? '';
    if (location.search || location.hash) history.replaceState(null, '', '/admin/reset');
  }
  const address = el('input', { type: 'email', name: 'email', autocomplete: 'username', required: true });
  const password = el('input', { type: 'password', name: 'password',
    autocomplete: reset ? 'new-password' : 'current-password', required: true, minlength: reset ? 12 : undefined, maxlength: 256 });
  const message = el('p', { class: 'danger', role: 'status' });
  const submit = el('button', { class: 'button primary', type: 'submit', disabled: reset && !token },
    reset ? 'Set new password' : forgot ? 'Send reset link' : 'Sign in');
  if (reset && !token) message.textContent = 'Open the reset link from your email or request a new link.';
  const form = el('form', { class: 'stack', onsubmit: async event => {
    event.preventDefault();
    submit.disabled = true;
    message.textContent = '';
    try {
      if (reset) {
        await api('auth/reset', { method: 'POST', data: { token, password: password.value }, retry: false });
        message.textContent = 'Password updated. You can sign in now.';
        submit.hidden = true;
      } else if (forgot) {
        await api('auth/forgot', { method: 'POST', data: { email: address.value }, retry: false });
        message.textContent = 'If the address is registered, a reset link will arrive by email.';
      } else {
        await api('auth/login', { method: 'POST', data: { email: address.value, password: password.value }, retry: false });
        location.replace('/admin');
      }
    } catch (error) {
      message.textContent = error.message;
    } finally {
      submit.disabled = false;
    }
  } },
  reset ? null : el('label', { class: 'field' }, 'Email', address),
  forgot ? null : el('label', { class: 'field' }, reset ? 'New password' : 'Password', password),
  submit, message);
  app.replaceChildren(el('main', { class: 'auth-page' }, el('section', { class: 'auth-card' },
    el('div', { class: 'identity' }, el('span', { class: 'mark' }, 'BK'), 'Portfolio Studio'),
    el('h1', {}, reset ? 'Choose a new password' : forgot ? 'Reset your password' : 'Admin sign in'),
    form,
    bar(el('a', { href: reset || forgot ? '/admin/login' : '/admin/forgot' },
      reset || forgot ? 'Back to sign in' : 'Forgot password?'),
      reset ? el('a', { href: '/admin/forgot' }, 'Request a new link') : el('a', { href: '/' }, 'Public portfolio')),
  )));
}

async function start() {
  const route = location.pathname.replace(/\/$/, '');
  if (['/admin/login', '/admin/reset', '/admin/forgot'].includes(route)) {
    authScreen(route.split('/').pop());
    return;
  }
  try {
    user = await api('auth/session');
    takeState(await api('admin/content'));
    await Promise.all(Object.keys(lists).map(key => loadList(key)));
    render();
  } catch (error) {
    if (error.status === 401) {
      location.replace('/admin/login');
      return;
    }
    app.replaceChildren(el('main', { class: 'auth-page' }, el('section', { class: 'auth-card stack' },
      el('h1', {}, 'CMS unavailable'), muted(error.message), bar(button('Retry', start), el('a', { href: '/' }, 'Public portfolio')),
    )));
  }
}

start();
