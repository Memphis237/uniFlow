<?php
// Notifications de la messagerie : cloche avec compteur de messages non lus + alerte quand un message arrive.
// Remplace le bouton cloche de header.php. Aucune table supplémentaire : tout vient de Messages / lier.
if (empty($user['Id_users'])) return;
?>
<button type="button" id="msgBell" class="relative text-slate-500 hover:text-teal-700" aria-label="Messages non lus" onclick="location.href='index.php?page=messages'">
    <i data-lucide="bell" class="w-5 h-5"></i>
    <b id="msgBellBadge" class="hidden absolute -right-2 -top-2 grid h-4 min-w-4 place-items-center rounded-full bg-rose-500 px-1 text-[10px] font-bold text-white">0</b>
</button>
<div id="msgToasts" class="pointer-events-none fixed right-5 top-[88px] z-[60] flex flex-col gap-2" aria-live="polite"></div>

<script>
(() => {
    const API = 'index.php?api=';
    const FALLBACK_MS = 20000;   // rafraîchissement de secours si le WebSocket est coupé
    const MAX_TOASTS = 3;

    const baseTitle = document.title;
    const onMessagesPage = new URLSearchParams(location.search).get('page') === 'messages';
    let lastId = 0, started = false, wsDelay = 4000, soonTimer = null, fallbackTimer = null;

    // Vrai si le message appartient à la conversation actuellement ouverte à l'écran
    function isOpen(n) {
        const p = new URLSearchParams(location.search);
        return onMessagesPage && Number(p.get('conversation')) === Number(n.conversation);
    }

    function setTotal(total) {
        const badge = document.getElementById('msgBellBadge');
        badge.classList.toggle('hidden', total === 0);
        badge.textContent = total > 99 ? '99+' : String(total);
        document.title = total > 0 ? '(' + total + ') ' + baseTitle : baseTitle;

        if (onMessagesPage) return;   // la page Messages met déjà à jour le badge du menu
        let navBadge = document.getElementById('navMessagesBadge');
        const navLink = document.querySelector('aside a[href="index.php?page=messages"]');
        if (total > 0) {
            if (!navBadge && navLink) {
                navBadge = document.createElement('b');
                navBadge.id = 'navMessagesBadge';
                navBadge.className = 'ml-auto grid h-5 min-w-5 place-items-center rounded-full bg-teal-600 px-1.5 text-white text-xs';
                navLink.append(navBadge);
            }
            if (navBadge) navBadge.textContent = String(total);
        } else if (navBadge) {
            navBadge.remove();
        }
    }

    function toast(n) {
        const box = document.getElementById('msgToasts');
        const t = document.createElement('div');
        t.className = 'pointer-events-auto flex max-w-sm cursor-pointer items-start gap-3 rounded-2xl border border-slate-200 bg-white px-4 py-3 shadow-lg';
        const icon = document.createElement('span');
        icon.textContent = '💬';
        const body = document.createElement('span');
        body.className = 'min-w-0 flex-1';
        const who = document.createElement('b');
        who.className = 'block truncate text-sm text-slate-900';
        who.textContent = n.sender;                       // textContent : aucune injection HTML possible
        const text = document.createElement('span');
        text.className = 'block break-words text-sm text-slate-600';
        text.textContent = n.preview;
        body.append(who, text);
        t.append(icon, body);
        t.addEventListener('click', () => { location.href = 'index.php?page=messages&conversation=' + Number(n.conversation); });
        box.append(t);
        while (box.children.length > MAX_TOASTS) box.firstChild.remove();
        setTimeout(() => t.remove(), 6000);
    }

    async function load() {
        try {
            const response = await fetch(API + 'messages-latest', { credentials: 'same-origin', cache: 'no-store', headers: { Accept: 'application/json' } });
            if (!response.ok) return;
            const data = await response.json();
            if (!Array.isArray(data.items)) return;

            const maxId = data.items.reduce((m, n) => Math.max(m, n.id), 0);
            if (started) {
                data.items.filter(n => n.id > lastId && !isOpen(n)).reverse().forEach(toast);
            }
            lastId = Math.max(lastId, maxId);
            started = true;
            setTotal(Number(data.total) || 0);
        } catch (e) { /* réseau coupé : on réessaiera */ }
    }

    function loadSoon() {
        clearTimeout(soonTimer);
        soonTimer = setTimeout(load, 150);
    }

    function scheduleFallback() {
        clearTimeout(fallbackTimer);
        fallbackTimer = setTimeout(() => {
            if (!document.hidden) load();
            scheduleFallback();
        }, FALLBACK_MS);
    }

    // Connexion WebSocket « globale » (conversation 0) : le serveur envoie déjà l'événement "unread"
    // aux destinataires d'un nouveau message, sur n'importe quelle page.
    async function connect() {
        try {
            const response = await fetch(API + 'chat-token&conversation=0', { credentials: 'same-origin' });
            const data = await response.json();
            if (!response.ok || !data.ticket) throw new Error('ticket');
            const scheme = location.protocol === 'https:' ? 'wss' : 'ws';
            const socket = new WebSocket(scheme + '://' + location.hostname + ':8081?ticket=' + encodeURIComponent(data.ticket));
            socket.addEventListener('open', () => { wsDelay = 4000; });
            socket.addEventListener('message', event => {
                let msg;
                try { msg = JSON.parse(event.data); } catch { return; }
                if (msg.type === 'unread') loadSoon();
            });
            socket.addEventListener('close', () => { setTimeout(connect, wsDelay); wsDelay = Math.min(wsDelay * 2, 60000); });
            socket.addEventListener('error', () => socket.close());
        } catch {
            setTimeout(connect, wsDelay);
            wsDelay = Math.min(wsDelay * 2, 60000);
        }
    }

    function init() {
        document.addEventListener('visibilitychange', () => { if (!document.hidden) loadSoon(); });
        load().then(() => { scheduleFallback(); connect(); });
    }

    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init); else init();
})();
</script>