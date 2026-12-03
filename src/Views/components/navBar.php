<?php
$navItems = [
    ['home', 'Découvrir', 'house'],
    ['services', 'Tous les services', 'layout-grid'],
    ['campus', 'Mon campus', 'calendar-days'],
    ['messages', 'Messages', 'message-square'],
    ['favorites', 'Mes favoris', 'heart'],
];

if (!isset($totalUnreadMessages) && isset($user['Id_users'])) {
    $unreadQuery = db()->prepare(
        'SELECT COUNT(*) FROM Messages m '
        . 'JOIN lier l ON l.Id_conversations = m.Id_conversations '
        . 'WHERE l.Id_users = :user '
        . 'AND m.Id_users <> :sender '
        . 'AND m.read_at IS NULL'
    );
    $unreadQuery->execute([
        'user' => $user['Id_users'],
        'sender' => $user['Id_users'],
    ]);
    $totalUnreadMessages = (int) $unreadQuery->fetchColumn();
}
?>
<style>
    .navbar-scroll {
        scrollbar-width: none;
        -ms-overflow-style: none;
    }

    .navbar-scroll::-webkit-scrollbar {
        display: none;
    }

    @media (max-width: 767px) {
        .navbar-scroll.is-open {
            display: flex;
            position: fixed;
            inset: 76px auto 0 0;
            width: min(300px, 86vw);
            z-index: 50;
            box-shadow: 16px 0 40px rgb(15 23 42 / 18%);
        }

        .mobile-nav-backdrop:not([hidden]) {
            display: block;
            position: fixed;
            inset: 76px 0 0;
            z-index: 40;
            width: 100%;
            border: 0;
            background: rgb(15 23 42 / 42%);
        }

        body.mobile-nav-open {
            overflow: hidden;
        }
    }

    .mobile-nav-backdrop[hidden] {
        display: none;
    }
</style>
<aside id="mainNavigation" class="navbar-scroll hidden md:flex fixed top-0 bottom-0 left-0 w-[260px] bg-white border-r border-slate-200 p-5 flex-col z-40 overflow-y-auto overscroll-contain">
    <a href="index.php?page=home" class="flex items-center gap-2 mb-9 px-1">
        <img src="assets/images/logo.png" alt="" class="h-12 w-12 rounded-xl object-contain">
        <span class="text-xl font-extrabold tracking-tight text-slate-900">
            UniFlow<span class="text-teal-600">.</span>
        </span>
    </a>

    <button
        onclick="toggleLocationModal()"
        class="mb-8 rounded-2xl border border-slate-200 p-3 flex items-center gap-3 text-left hover:bg-slate-50"
    >
        <span class="rounded-xl bg-teal-50 p-2 text-teal-600">
            <i data-lucide="graduation-cap" class="w-5 h-5"></i>
        </span>
        <span class="flex-1">
            <b class="block text-sm">Mon campus</b>
            <small class="text-slate-500">
                <?= htmlspecialchars(
                    trim((string) ($user['city'] ?? '') . ' ' . (string) ($user['country'] ?? ''))
                        ?: (trim((string) ($user['adresse'] ?? '') . ' ' . (string) ($user['postal_code'] ?? ''))
                            ?: 'Ajouter mon adresse'),
                    ENT_QUOTES,
                    'UTF-8'
                ) ?>
            </small>
        </span>
        <i data-lucide="circle" class="w-2 h-2 fill-teal-500 text-teal-500"></i>
    </button>

    <p class="text-[11px] uppercase tracking-[.2em] font-bold text-slate-400 px-3 mb-3">
        Mon espace
    </p>
    <nav class="space-y-1">
        <?php foreach ($navItems as [$key, $label, $icon]): ?>
            <?php $isCurrentPage = ($currentPage ?? '') === $key; ?>
            <a
                href="index.php?page=<?= $key ?>"
                <?= $isCurrentPage ? 'aria-current="page"' : '' ?>
                class="flex items-center gap-3 px-3 py-3 rounded-xl <?= $isCurrentPage
                    ? 'bg-teal-50 text-teal-700 font-semibold'
                    : 'text-slate-600 hover:bg-slate-50' ?>"
            >
                <i data-lucide="<?= $icon ?>" class="w-5 h-5"></i>
                <?= $label ?>
                <?php if ($key === 'campus'): ?>
                    <small class="ml-auto rounded bg-cyan-50 text-cyan-700 px-1.5 py-0.5">
                        Nouveau
                    </small>
                <?php elseif ($key === 'messages' && ($totalUnreadMessages ?? 0) > 0): ?>
                    <b
                        id="navMessagesBadge"
                        class="ml-auto grid h-5 min-w-5 place-items-center rounded-full bg-teal-600 px-1.5 text-white text-xs"
                    >
                        <?= (int) $totalUnreadMessages ?>
                    </b>
                <?php endif; ?>
            </a>
        <?php endforeach; ?>
    </nav>

    <div class="mt-8 rounded-2xl bg-teal-50 border border-teal-100 p-4">
        <i data-lucide="sparkles" class="w-5 h-5 text-teal-600 mb-2"></i>
        <b class="block text-sm">Ton talent a de la valeur.</b>
        <p class="text-xs text-slate-500 mt-1 mb-3">
            Partage tes savoir-faire et meuble tes fins de mois.
        </p>
        <button
            onclick="toggleServiceModal()"
            class="w-full bg-white rounded-lg border border-teal-100 py-2 text-sm text-teal-700"
        >
            Proposer un service +
        </button>
    </div>

    <div class="mt-auto border-t border-slate-100 pt-4 space-y-1">
        <a
            href="index.php?page=profile"
            class="flex items-center gap-3 px-3 py-2 rounded-lg <?= ($currentPage ?? '') === 'profile'
                ? 'bg-teal-50 text-teal-700'
                : 'text-slate-500 hover:bg-slate-50' ?>"
        >
            <i data-lucide="user-round" class="w-5 h-5"></i>
            Mon profil
        </a>
        <a
            href="index.php?page=help"
            <?= ($currentPage ?? '') === 'help' ? 'aria-current="page"' : '' ?>
            class="flex items-center gap-3 rounded-lg px-3 py-2 <?= ($currentPage ?? '') === 'help'
                ? 'bg-teal-50 text-teal-700 font-semibold'
                : 'text-slate-500 hover:bg-slate-50' ?>"
        >
            <i data-lucide="circle-help" class="w-5 h-5"></i>
            Aide & conseils
        </a>
        <form action="index.php?page=logout" method="post">
            <input type="hidden" name="page" value="logout">
            <input type="hidden" name="csrf_token" value="<?= htmlspecialchars(auth_csrf_token(), ENT_QUOTES, 'UTF-8') ?>">
            <button
                type="submit"
                class="flex w-full items-center gap-3 rounded-lg px-3 py-2 text-left text-sm font-medium text-slate-500 transition hover:bg-rose-50 hover:text-rose-700"
            >
                <i data-lucide="log-out" class="w-5 h-5"></i>
                Se déconnecter
            </button>
        </form>
        <div class="pt-3 flex items-center gap-3">
            <span class="w-9 h-9 rounded-full bg-teal-100 text-teal-800 flex items-center justify-center font-bold overflow-hidden">
                <?php if (!empty($user['avatar'])): ?>
                    <img
                        src="<?= htmlspecialchars($user['avatar'], ENT_QUOTES, 'UTF-8') ?>"
                        alt=""
                        class="w-full h-full object-cover"
                    >
                <?php else: ?>
                    <?= htmlspecialchars(
                        mb_strtoupper(mb_substr($userName, 0, 1)),
                        ENT_QUOTES,
                        'UTF-8'
                    ) ?>
                <?php endif; ?>
            </span>
            <span>
                <b class="block text-sm">
                    <?= htmlspecialchars($userName, ENT_QUOTES, 'UTF-8') ?>
                </b>
                <small class="text-slate-500">Étudiant vérifié</small>
            </span>
        </div>
    </div>
</aside>
<button type="button" class="mobile-nav-backdrop" data-mobile-nav-backdrop aria-label="Fermer le menu de navigation" hidden></button>
<main class="w-full md:ml-[260px] min-w-0">
