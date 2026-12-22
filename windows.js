const glyph = name => `<svg aria-hidden="true"><use href="#${name}"/></svg>`

const trafficLights = `
  <div class="lights">
    <button type="button" class="close" aria-label="Close window"></button>
    <button type="button" class="minimize" aria-label="Minimize window"></button>
    <button type="button" class="zoom" aria-label="Zoom window"></button>
  </div>`

function safari(host, content) {
  return `
    <div class="toolbar">
      ${trafficLights}
      ${glyph('sidebar')}${glyph('back')}${glyph('next')}
      <div class="address">${glyph('sidebar')}${host}${glyph('refresh')}</div>
      ${glyph('share')}${glyph('plus')}${glyph('tabs')}
    </div>
    ${content}`
}

const notes = `
  <div class="toolbar">
    ${trafficLights}
    ${glyph('edit')}<b>Aa</b>${glyph('checklist')}${glyph('share')}${glyph('search')}
  </div>
  <div class="note">
    <small>March 18 at 10:32 AM</small>
    <div class="window-title">Japan trip 🇯🇵</div>
    <p>April 3 – 12</p>
    <ul>
      <li class="done">Book flights to Tokyo</li>
      <li class="done">Reserve the ryokan</li>
      <li>Pick up rail passes</li>
      <li>Sunrise at Lake Kawaguchi</li>
      <li>Walk through Gion</li>
    </ul>
    <img alt="" src="garden.webp" draggable="false">
  </div>`

const files = [
  ['train', 'Enoshima.jpg'], ['garden','Garden.jpg'],
  ['fuji','Fuji.jpg'], ['kyoto','Kyoto.jpg']
]
const finder = `
  <div class="toolbar">
    ${trafficLights}
    ${glyph('back')}${glyph('next')}<strong>Japan</strong>${glyph('grid')}${glyph('share')}${glyph('search')}
  </div>
  <div class="folder">
    <aside><b>Favorites</b>
      <span>${glyph('recent')}Recents</span>
      <span>${glyph('monitor')}Desktop</span>
      <span>${glyph('file')}Documents</span>
      <span class="folder-active">${glyph('file')}Japan</span>
    </aside>
    <div class="photos">
      ${files.map(([image, name]) => `<div><img src="${image}.webp" alt="" draggable="false">${name}</div>`).join('')}
    </div>
  </div>`

const windows = [
  {
    key: 'fuji', app: 'Safari', title: 'Mount Fuji',
    html: safari('japan.travel', `
      <div class="fuji-photo">
        <div class="window-title">Mount Fuji</div>
      </div>`)
  },
  {
    key: 'kyoto', app: 'Safari', title: 'A day in Kyoto',
    html: safari('visit.kyoto', `
      <div class="kyoto-photo"><div class="window-title">A day in Kyoto</div></div>`)
  },
  {key: 'notes', app: 'Notes', title: 'Japan trip', html: notes},
  {key: 'finder', app: 'Finder', title: 'Japan', html: finder}
]

const dockApps = ['Finder', 'Safari', 'Messages', 'Mail', 'Photos', 'Calendar', 'Notes',
  'Music', 'App Store', 'System Settings', 'Flick', 'Downloads', 'Trash']

function iconPath(app) {
  return app === 'Flick' ? 'icon.png' : `icons/${app.toLowerCase().replace(' ', '-')}.webp`
}

function buildDesktop() {
  const workspace = document.getElementById('workspace')
  const previews = document.getElementById('previews')
  const dock = document.getElementById('dock')

  for (const [index, item] of windows.entries()) {
    const label = `${item.title}, ${item.app}`
    const panel = document.createElement('div')
    panel.className = `win ${item.key}`
    panel.dataset.index = index
    panel.role = 'group'
    panel.ariaLabel = label
    panel.innerHTML = item.html
    for (const element of panel.children) {
      if (!element.matches('.toolbar')) element.ariaHidden = 'true'
    }
    workspace.append(panel)
    item.panel = panel

    const preview = document.createElement('button')
    preview.type = 'button'
    preview.className = 'preview'
    preview.dataset.index = index
    preview.ariaLabel = `Switch to ${label}`
    const image = panel.cloneNode(true)
    image.classList.add('miniature')
    image.removeAttribute('data-index')
    image.ariaHidden = 'true'
    image.querySelectorAll('button').forEach(button => button.replaceWith(document.createElement('i')))
    preview.innerHTML = `
      <span class="thumbnail"><img alt="" src="${iconPath(item.app)}" draggable="false"></span>
      <strong>${item.title}</strong><small>${item.app}</small>`
    preview.querySelector('.thumbnail').prepend(image)
    previews.append(preview)
    item.preview = preview
  }

  for (const app of dockApps) {
    const running = app === 'Flick' || windows.some(item => item.app === app)
    const icon = document.createElement(running ? 'button' : 'span')
    icon.className = 'dock-app'
    icon.dataset.app = app
    if (running) {
      icon.type = 'button'
      icon.ariaLabel = app === 'Flick' ? 'Show Flick switcher' : `Show ${app} windows`
    } else {
      icon.ariaHidden = 'true'
    }
    icon.innerHTML = app === 'Calendar'
      ? '<span class="calendar"><b></b><span></span></span>'
      : `<img alt="" src="${iconPath(app)}" draggable="false">`
    dock.append(icon)
  }
}

buildDesktop()
