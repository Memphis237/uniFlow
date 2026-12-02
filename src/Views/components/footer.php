</main>
</div>

<footer class="md:ml-[260px] flex flex-wrap justify-between gap-3 border-t border-slate-200 bg-white px-8 py-6 text-xs text-slate-400">
    <span><b class="text-slate-600">UniFlow.</b> Le talent est juste à côté.</span>
    <span>Fait pour les étudiants, avec les étudiants.</span>
    <a href="index.php?page=help" class="text-slate-500">Une question ?</a>
</footer>

<?php
require __DIR__ . '/modals/service.php';
require __DIR__ . '/modals/location.php';
?>

<script>
(() => {
    const toggle = document.querySelector('[data-mobile-nav-toggle]');
    const navigation = document.getElementById('mainNavigation');
    const backdrop = document.querySelector('[data-mobile-nav-backdrop]');
    if (!toggle || !navigation || !backdrop) return;

    const closeMenu = () => {
        navigation.classList.remove('is-open');
        document.body.classList.remove('mobile-nav-open');
        backdrop.hidden = true;
        toggle.setAttribute('aria-expanded', 'false');
        toggle.setAttribute('aria-label', 'Ouvrir le menu de navigation');
    };
    const openMenu = () => {
        navigation.classList.add('is-open');
        document.body.classList.add('mobile-nav-open');
        backdrop.hidden = false;
        toggle.setAttribute('aria-expanded', 'true');
        toggle.setAttribute('aria-label', 'Fermer le menu de navigation');
    };

    toggle.addEventListener('click', () => {
        navigation.classList.contains('is-open') ? closeMenu() : openMenu();
    });
    backdrop.addEventListener('click', closeMenu);
    navigation.addEventListener('click', (event) => {
        if (event.target.closest('a, button')) closeMenu();
    });
    document.addEventListener('keydown', (event) => {
        if (event.key === 'Escape') closeMenu();
    });
    window.addEventListener('resize', () => {
        if (window.innerWidth >= 768) closeMenu();
    });
})();
</script>
<script src="assets/js/services.js" defer></script>
<script src="assets/js/chat-notifications.js?v=3" defer></script>
</body>
</html>
