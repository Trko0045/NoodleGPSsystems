'use strict';

// NoodleGPSSystems NUI. Receives small, typed messages from client/main.lua:
//   config, visible, label, postal, speed, limit, advisory, menu
// Rules: text only ever goes in through textContent (never innerHTML), and anything that becomes a
// CSS class or style is validated first.

(() => {
    const RESOURCE = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'NoodleGPSSystems';
    const $ = (id) => document.getElementById(id);

    const el = {
        label: $('label'),
        direction: $('direction'),
        street: $('street'),
        zone: $('zone'),

        postal: $('postal'),
        postalName: $('postal-name'),
        postalCode: $('postal-code'),
        postalDistance: $('postal-distance'),

        menu: $('menu'),
        menuTitle: $('menu-title'),
        menuList: $('menu-list'),
        menuHint: $('menu-hint'),
        menuClose: $('menu-close'),

        speed: $('speed'),
        sign: $('sign'),
        background: $('background'),
        numerals: $('numerals'),
        advisory: $('advisory-sign'),
        advisoryBackground: $('advisory-background'),
        advisoryLabel: $('advisory-label'),
        advisoryNumerals: $('advisory-numerals'),
    };

    const SAFE_NAME = /^[a-z-]+$/;
    const SAFE_COLOR = /^rgb\(\d{1,3},\d{1,3},\d{1,3}\)$/;

    const isName = (value) => typeof value === 'string' && SAFE_NAME.test(value);
    const num = (value, fallback = 0) => {
        const n = Number(value);
        return Number.isFinite(n) ? n : fallback;
    };
    const clamp = (value, min, max) => Math.min(Math.max(value, min), max);
    const text = (value) => (value === undefined || value === null ? '' : String(value));
    const setVisible = (node, visible) => node.classList.toggle('hidden', !visible);

    // ---- speed sign state ----
    let signType = '';
    let onChangeOnly = false;
    let changeWait = 3000;
    let flashTimer = 0;
    const swapTimers = new WeakMap();

    // Changes a number; with `fade` it dims first so the swap is not abrupt.
    function swapText(node, value, fade) {
        clearTimeout(swapTimers.get(node));

        if (!fade) {
            node.textContent = value;
            node.classList.remove('dim');
            return;
        }

        node.classList.add('dim');
        swapTimers.set(node, setTimeout(() => {
            node.textContent = value;
            node.classList.remove('dim');
        }, 200));
    }

    // "Only show on change" mode: show the sign, hide it again after `changeWait` ms.
    function flash() {
        setVisible(el.sign, true);
        clearTimeout(flashTimer);
        flashTimer = setTimeout(() => {
            flashTimer = 0;
            setVisible(el.sign, false);
        }, changeWait);
    }

    // Config.Theme -> CSS variables (numbers are clamped, colours are rebuilt from numbers)
    function applyTheme(t) {
        const root = document.documentElement.style;
        const rgb = (c, f) => {
            c = c || {};
            return [c.r, c.g, c.b].map((v, i) => Math.round(clamp(num(v, f[i]), 0, 255))).join(',');
        };
        root.setProperty('--accent', `rgb(${rgb(t.accent, [240, 200, 80])})`);
        root.setProperty('--panel', `rgba(${rgb(t.panel, [18, 20, 26])},${clamp(num(t.opacity, 0.78), 0, 1)})`);
        root.setProperty('--radius', `${clamp(num(t.radius, 10), 0, 30)}px`);
        root.setProperty('--ui-scale', String(clamp(num(t.scale, 1), 0.5, 2)));
    }

    // Fire-and-forget callback to the game script
    function post(name, body) {
        fetch(`https://${RESOURCE}/${name}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify(body || {}),
        }).catch(() => {});
    }

    // Settings menu. Rows are built with createElement/textContent only.
    function renderMenu(d) {
        el.menuTitle.textContent = text(d.title);
        el.menuHint.textContent = text(d.hint);
        el.menuList.replaceChildren();

        const items = Array.isArray(d.items) ? d.items.slice(0, 16) : [];
        for (const item of items) {
            if (!item || !isName(item.id)) continue;

            const row = document.createElement('li');
            const label = document.createElement('span');
            label.textContent = text(item.label);

            const toggle = document.createElement('button');
            toggle.type = 'button';
            toggle.className = 'switch';
            toggle.setAttribute('role', 'switch');
            toggle.setAttribute('aria-checked', item.value === true ? 'true' : 'false');
            toggle.setAttribute('aria-label', text(item.label));
            toggle.addEventListener('click', () => {
                post('menuToggle', { id: item.id, value: toggle.getAttribute('aria-checked') !== 'true' });
            });

            row.append(label, toggle);
            el.menuList.append(row);
        }
    }

    const handlers = {
        config(d) {
            applyTheme(d.theme || {});

            const label = d.label || {};
            el.label.style.left = `${clamp(num(label.x, 17.55), 0, 100)}%`;
            el.label.style.bottom = `${clamp(num(label.y, 4.4), 0, 100)}%`;

            const postal = d.postal || {};
            el.postal.style.left = `${clamp(num(postal.x, 17.55), 0, 100)}%`;
            el.postal.style.bottom = `${clamp(num(postal.y, 0.6), 0, 100)}%`;
            el.postalName.textContent = text(postal.name);

            const speed = d.speed || {};
            if (isName(speed.sign)) {
                signType = speed.sign;
                el.background.className = `background-${signType}`;
                el.numerals.className = `numerals-${signType}`;
            }

            if (isName(speed.advisory)) {
                el.advisoryBackground.className = `advisory-background-${speed.advisory}`;
                el.advisoryLabel.className = `advisory-label-${speed.advisory}`;
                el.advisoryNumerals.className = `advisory-numerals-${speed.advisory}`;
            }

            onChangeOnly = speed.onChange === true;
            changeWait = clamp(num(speed.wait, 3000), 500, 60000);
            setVisible(el.sign, !onChangeOnly);

            el.speed.style.setProperty('--speed-left', `${clamp(num(speed.left, 25), 0, 100)}vh`);
            el.speed.style.setProperty('--speed-bottom', `${clamp(num(speed.bottom, 3), 0, 100)}vh`);
            el.speed.style.setProperty('--speed-scale', String(clamp(num(speed.scale, 0.3), 0.05, 3)));
        },

        // Pause menu / hidden HUD
        visible(d) {
            document.body.classList.toggle('off', d.value === false);
        },

        label(d) {
            if (!d.show) {
                setVisible(el.label, false);
                return;
            }

            el.direction.textContent = text(d.direction);
            el.street.textContent = text(d.street);
            el.zone.textContent = text(d.zone);
            if (typeof d.color === 'string' && SAFE_COLOR.test(d.color)) {
                el.label.style.setProperty('--accent', d.color);
            }
            setVisible(el.label, true);
        },

        postal(d) {
            if (!d.show) {
                setVisible(el.postal, false);
                return;
            }

            el.postalCode.textContent = text(d.code);
            el.postalDistance.textContent = String(Math.round(num(d.distance)));
            el.postal.classList.toggle('muted', d.muted === true);
            setVisible(el.postal, true);
        },

        menu(d) {
            if (d.open !== true) {
                setVisible(el.menu, false);
                return;
            }

            renderMenu(d);
            setVisible(el.menu, true);
        },

        speed(d) {
            if (d.show) {
                setVisible(el.speed, true);
                return;
            }

            setVisible(el.speed, false);
            // Collapse the advisory sign once the fade-out is done
            setTimeout(() => {
                if (el.speed.classList.contains('hidden')) setVisible(el.advisory, false);
            }, 500);
        },

        limit(d) {
            const value = Math.round(num(d.value));
            el.numerals.classList.toggle(`numerals-cramp-${signType}`, value >= 100);
            swapText(el.numerals, String(value), d.fade === true);
            if (onChangeOnly) flash();
        },

        advisory(d) {
            if (!d.show) {
                setVisible(el.advisory, false);
                return;
            }

            swapText(el.advisoryNumerals, String(Math.round(num(d.value))), d.fade === true);
            el.advisoryLabel.textContent = text(d.label);
            setVisible(el.advisory, true);
        },
    };

    window.addEventListener('message', (event) => {
        const message = event.data;
        if (!message || typeof message.type !== 'string') return;

        if (Object.prototype.hasOwnProperty.call(handlers, message.type)) {
            handlers[message.type](message);
        }
    });

    el.menuClose.addEventListener('click', () => post('menuClose'));
    window.addEventListener('keydown', (event) => {
        if (!el.menu.classList.contains('hidden') && (event.key === 'Escape' || event.key === 'Backspace')) {
            event.preventDefault();
            post('menuClose');
        }
    });

    // Tell the game script we are loaded (it answers with the config). Retries in case the
    // script's callback was not registered yet.
    async function announce(retries) {
        try {
            const response = await fetch(`https://${RESOURCE}/ready`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json; charset=UTF-8' },
                body: '{}',
            });
            if (response.ok) return;
        } catch (_) { /* retry below */ }

        if (retries > 0) setTimeout(() => announce(retries - 1), 500);
    }

    announce(20);
})();
