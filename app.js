const desktop = document.getElementById('desktop')
const workspace = document.getElementById('workspace')
const dock = document.getElementById('dock')
const switcher = document.getElementById('switcher')
const shortcut = document.getElementById('shortcut')
const shade = document.getElementById('shade')
const statusText = document.getElementById('status')
const reduceMotion = matchMedia('(prefers-reduced-motion: reduce)')

const flickMenu = document.querySelector('.flick-menu')
document.addEventListener('click', event => {
  if (!flickMenu.contains(event.target) || event.target.closest('a')) flickMenu.open = false
})
flickMenu.addEventListener('focusout', event => {
  if (event.relatedTarget && !flickMenu.contains(event.relatedTarget)) flickMenu.open = false
})
flickMenu.addEventListener('keydown', event => {
  if (event.key === 'Escape' && flickMenu.open) {
    flickMenu.open = false
    flickMenu.querySelector('summary').focus()
  }
})

let order = [...windows]
const available = (source = order) => source.filter(item => !item.closed)
const candidatesFor = mode => available(mode === 'keyboard' ? order : windows)
let selected = windows[1]
let mode = 'preview'
let timer
let pressTimer
let drag

function updateClock() {
  const now = new Date()
  const day = now.toLocaleDateString('en-US', { weekday: 'short' })
  const month = now.toLocaleDateString('en-US', { month: 'short', day: 'numeric' })
  const time = now.toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' })
  const compact = desktop.clientWidth < 620
  document.getElementById('clock').textContent = compact ? `${day}  ${time}` : `${day} ${month}   ${time}`
  dock.querySelector('.calendar b').textContent = day
  dock.querySelector('.calendar span').textContent = now.getDate()
}

function updateDesktop() {
  const active = order.find(item => !item.panel.hidden)
  const app = active?.app || 'Finder'
  for (const [index, item] of order.entries()) {
    item.panel.style.zIndex = windows.length - index
    item.panel.classList.toggle('front', item === active)
    item.preview.hidden = Boolean(item.closed)
    item.panel.querySelectorAll('button').forEach(button => {
      button.tabIndex = item === active ? 0 : -1
    })
  }
  for (const icon of dock.querySelectorAll('button')) {
    icon.classList.toggle('running', icon.dataset.app === 'Flick' ||
      windows.some(item => item.app === icon.dataset.app && !item.closed))
  }
  document.getElementById('active-app').textContent = app
  document.getElementById('app-menu').textContent = {Finder: 'Go', Notes: 'Format', Safari: 'History'}[app]
  document.getElementById('bookmarks').hidden = app !== 'Safari'
}

function pulseKeys() {
  clearTimeout(pressTimer)
  shortcut.classList.add('pressed')
  pressTimer = setTimeout(() => shortcut.classList.remove('pressed'), 145)
}

function highlight(item) {
  selected = item
  for (const candidate of windows) {
    candidate.preview.classList.toggle('selected', candidate === selected)
    candidate.preview.setAttribute('aria-pressed', candidate === selected)
  }
  statusText.textContent = `${item.title}, ${item.app} selected`
}

function dismiss() {
  clearTimeout(timer)
  mode = 'idle'
  if (switcher.contains(document.activeElement)) shortcut.focus({ preventScroll: true })
  switcher.hidden = true
  shade.classList.add('off')
  shortcut.setAttribute('aria-expanded', 'false')
}

function activate(item, animate = true) {
  dismiss()
  item.closed = false
  item.panel.hidden = false
  if (animate && !reduceMotion.matches) {
    item.panel.animate([
      {transform: 'scale(.966)', opacity: .8},
      {transform: 'scale(1)', opacity: 1}
    ], {duration: 190, easing: 'cubic-bezier(.15,.83,.3,1)'})
  }
  order = [item, ...order.filter(other => other !== item)]
  updateDesktop()
  statusText.textContent = `${item.title}, ${item.app} is now in front`
}

function reveal(nextMode, item) {
  clearTimeout(timer)
  if (switcher.hidden && !reduceMotion.matches) {
    switcher.animate([{opacity: 0, transform: 'translate(-50%, -50%) scale(.97)'}, {opacity: 1, transform: 'translate(-50%, -50%)'}],
      {duration: 125, easing: 'ease-out'})
  }
  mode = nextMode
  const strip = document.getElementById('previews')
  const candidates = candidatesFor(nextMode)
  candidates.forEach((item, index) => {
    if (strip.children[index] !== item.preview) strip.insertBefore(item.preview, strip.children[index])
  })
  switcher.hidden = false
  shade.classList.remove('off')
  shortcut.setAttribute('aria-expanded', 'true')
  highlight(item)
}

function restoreIfEmpty() {
  if (available().length >= 2) return
  for (const item of windows) {
    item.closed = false
    item.panel.hidden = false
  }
  updateDesktop()
}

function cycle(direction, nextMode) {
  restoreIfEmpty()
  // The keyboard follows window stacking order. The demo button tours all four windows.
  const candidates = candidatesFor(nextMode)
  const active = order.find(item => !item.panel.hidden)
  const initial = mode === 'idle' || mode === 'preview'
  const from = initial ? active : selected
  const index = candidates.indexOf(from)
  const next = candidates[(index + direction + candidates.length) % candidates.length]
  reveal(nextMode, next)
  pulseKeys()
  if (nextMode === 'click') timer = setTimeout(() => activate(selected), 580)
}

shortcut.addEventListener('click', () => cycle(1, 'click'))
for (const item of windows) {
  item.preview.addEventListener('click', () => activate(item))
  item.preview.addEventListener('pointermove', event => {
    if (event.pointerType !== 'mouse' || (!event.movementX && !event.movementY)) return
    if (mode === 'click') {
      clearTimeout(timer)
      mode = 'browse'
    }
    if (item !== selected) highlight(item)
  })
  item.preview.addEventListener('focus', () => {
    clearTimeout(timer)
    mode = 'browse'
    highlight(item)
  })
}

dock.addEventListener('click', event => {
  const button = event.target.closest('button')
  if (!button) return
  const app = button.dataset.app
  if (app === 'Flick') {
    if (!switcher.hidden) return dismiss()
    restoreIfEmpty()
    reveal('browse', available().find(item => item !== order[0]) || order[0])
    return
  }
  const group = order.filter(item => item.app === app)
  const target = group.find(item => item.panel.hidden) || group.at(-1)
  activate(target)
})

function finishDrag(event) {
  if (!drag || drag.id !== event.pointerId) return
  drag = null
}

desktop.addEventListener('pointerdown', event => {
  if (event.button !== 0 || event.target.closest('.switcher, .dock, #shortcut')) return
  if (mode === 'keyboard') return dismiss()
  const panel = event.target.closest('.win')
  if (!panel) {
    dismiss()
    return
  }
  const item = windows[panel.dataset.index]
  if (event.target.closest('.lights button')) return
  activate(item, false)
  desktop.focus({preventScroll: true})
  if (!event.target.closest('.toolbar') || panel.classList.contains('zoomed')) return
  panel.setPointerCapture(event.pointerId)
  drag = {id: event.pointerId, panel, x: event.clientX - panel.offsetLeft, y: event.clientY - panel.offsetTop}
})

workspace.addEventListener('pointermove', event => {
  if (!drag || drag.id !== event.pointerId) return
  const {panel, x, y} = drag
  const width = workspace.clientWidth
  const height = workspace.clientHeight
  const left = Math.max(0, Math.min(event.clientX - x, width - panel.offsetWidth))
  const top = Math.max(0, Math.min(event.clientY - y, shortcut.offsetTop - workspace.offsetTop - panel.offsetHeight - 4))
  panel.style.setProperty('--x', left / width * 100 + '%')
  panel.style.setProperty('--y', top / height * 100 + '%')
})
workspace.addEventListener('lostpointercapture', finishDrag)
workspace.addEventListener('pointercancel', finishDrag)
workspace.addEventListener('pointerup', finishDrag)

workspace.addEventListener('click', event => {
  const button = event.target.closest('.lights button')
  if (!button) return
  const panel = button.closest('.win')
  const item = windows[panel.dataset.index]
  if (button.classList.contains('zoom')) {
    activate(item, false)
    panel.classList.toggle('zoomed')
    return
  }
  dismiss()
  item.closed = button.classList.contains('close')
  item.panel.hidden = true
  updateDesktop()
  shortcut.focus({ preventScroll: true })
  statusText.textContent = `${item.title} ${item.closed ? 'closed' : 'minimized'}. Reopen with ${item.app} in the Dock.`
})

desktop.addEventListener('keydown', event => {
  if (event.metaKey || event.ctrlKey) return
  const direction = event.shiftKey ? -1 : 1
  if (event.key === 'Tab' && event.altKey) {
    event.preventDefault()
    cycle(direction, 'keyboard')
  } else if (event.key === 'ArrowRight' || event.key === 'ArrowLeft') {
    event.preventDefault()
    cycle(event.key === 'ArrowRight' ? 1 : -1, event.altKey ? 'keyboard' : 'browse')
  } else if (!switcher.hidden && event.key === 'Escape') {
    event.preventDefault()
    dismiss()
    statusText.textContent = 'Window switching canceled'
  } else if (!switcher.hidden && event.key === 'Enter' &&
      (mode === 'keyboard' || switcher.contains(event.target) || event.target === desktop ||
        (mode === 'browse' && event.target === shortcut))) {
    event.preventDefault()
    activate(selected)
  }
})

document.addEventListener('keyup', event => {
  if (event.key === 'Alt' && mode === 'keyboard') activate(selected)
})
window.addEventListener('blur', () => {
  if (mode === 'keyboard') dismiss()
})
desktop.addEventListener('focusout', event => {
  if (mode === 'keyboard' && !desktop.contains(event.relatedTarget)) dismiss()
})

let compact
new ResizeObserver(() => {
  const narrow = desktop.clientWidth < 620
  if (narrow === compact) return
  compact = narrow
  updateClock()
  for (const {panel} of windows) {
    panel.style.removeProperty('--x')
    panel.style.removeProperty('--y')
  }
}).observe(desktop)

setInterval(updateClock, 15000)
updateClock()
updateDesktop()
reveal('preview', selected)
