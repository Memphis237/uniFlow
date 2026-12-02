(() => {
  function updateUnreadBadge(data) {
    const link = document.querySelector('a[href="index.php?page=messages"]');
    let badge = document.getElementById('navMessagesBadge');
    if (Number(data.total) > 0) {
      if (!badge && link) {
        badge = document.createElement('b');
        badge.id = 'navMessagesBadge';
        badge.className =
          'ml-auto grid h-5 min-w-5 place-items-center rounded-full bg-teal-600 px-1.5 text-xs text-white';
        link.append(badge);
      }
      if (badge) badge.textContent = String(data.total);
    } else {
      badge?.remove();
    }
  }

  async function connectNotifications() {
    try {
      const response = await fetch('index.php?api=chat-token&conversation=0');
      const data = await response.json();
      if (!response.ok) return;
      const counts = data.unreadCounts || {};
      updateUnreadBadge({
        total: Object.values(counts).reduce(
          (sum, count) => sum + Number(count),
          0,
        ),
      });

      const socket = new WebSocket(
        `${data.websocketUrl}?ticket=${encodeURIComponent(data.ticket)}`,
      );
      socket.addEventListener('message', (event) => {
        try {
          const message = JSON.parse(event.data);
          if (message.type === 'unread') updateUnreadBadge(message);
        } catch {
          // Ignore malformed relay messages.
        }
      });
      socket.addEventListener('close', () =>
        window.setTimeout(connectNotifications, 5000),
      );
      socket.addEventListener('error', () => socket.close());
    } catch {
      window.setTimeout(connectNotifications, 7000);
    }
  }

  connectNotifications();
})();
