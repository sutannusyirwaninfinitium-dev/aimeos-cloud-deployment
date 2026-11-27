#!/usr/bin/env bash
# Membuat project Laravel + Aimeos di folder repo ini (jalankan SEKALI).
# Butuh: Docker. Tidak perlu PHP/Composer terpasang di komputer.
set -euo pipefail

ROOT="$(pwd)"
[ -f artisan ] && { echo "Laravel sudah ada, bootstrap dilewati."; exit 0; }
command -v docker >/dev/null || { echo "Docker belum terpasang."; exit 1; }

WORK="$(mktemp -d)"
USERFLAG="$(id -u):$(id -g)"

composer_in() {  # composer di dalam folder $1, argumen sisanya untuk composer
  local dir="$1"; shift
  docker run --rm -u "$USERFLAG" -e COMPOSER_HOME=/tmp/composer \
    -v "$WORK":/app -w "$dir" composer:2 "$@"
}
php_in_shop() {
  docker run --rm -u "$USERFLAG" -v "$WORK":/app -w /app/shop \
    --entrypoint php composer:2 "$@"
}

echo ">> 1/6 Membuat skeleton Laravel"
composer_in /app create-project laravel/laravel shop --no-interaction --ignore-platform-reqs

echo ">> 2/6 Memasang Aimeos + Breeze"
composer_in /app/shop config minimum-stability dev
composer_in /app/shop config prefer-stable true
composer_in /app/shop require "aimeos/aimeos-laravel:~2026.10" laravel/breeze symfony/mailer -W \
  --no-interaction --no-scripts --ignore-platform-reqs
composer_in /app/shop config --json scripts.post-update-cmd \
  '["@php artisan vendor:publish --tag=laravel-assets --ansi --force","@php artisan vendor:publish --tag=public --ansi","\\Aimeos\\Shop\\Composer::join"]'

echo ">> 3/6 Menjalankan Breeze (blade)"
php_in_shop artisan package:discover --ansi
php_in_shop artisan breeze:install blade --no-interaction || \
  echo "(peringatan: npm tidak ada di container, tidak masalah, asset di-build saat docker build)"
[ -f "$WORK/shop/resources/views/auth/login.blade.php" ] || { echo "Breeze gagal terpasang"; exit 1; }

echo ">> 4/6 Patch route /profile dan Gate admin"
cat > "$WORK/shop/_patch.php" <<'PHP'
<?php
// route /profile -> /profile/me (agar tidak bentrok dengan route Aimeos)
$r = 'routes/web.php';
file_put_contents($r, str_replace("'/profile'", "'/profile/me'", file_get_contents($r)));

// Gate 'admin' untuk admin panel Aimeos
$f = 'app/Providers/AppServiceProvider.php';
$c = file_get_contents($f);
if (!str_contains($c, "Gate::define('admin'")) {
    $gate = <<<'G'
        \Illuminate\Support\Facades\Gate::define('admin', function ($user, $class, $roles) {
            if (isset($user->superuser) && $user->superuser) {
                return true;
            }
            return app('\Aimeos\Shop\Base\Support')->checkUserGroup($user, $roles);
        });
G;
    $c = preg_replace_callback('/(public function boot\(\)[^{]*\{)(.*?)(\n    \})/s',
        function ($m) use ($gate) {
            $body = trim($m[2]);
            if ($body === '//') { $body = ''; }
            return $m[1] . "\n" . ($body !== '' ? "        $body\n" : '') . $gate . $m[3];
        }, $c, 1);
    file_put_contents($f, $c);
}
PHP
php_in_shop _patch.php
rm "$WORK/shop/_patch.php"

echo ">> 5/6 Menyalin ke repo (file kit tidak ditimpa)"
rm -rf "$WORK/shop/vendor" "$WORK/shop/node_modules"
cp -an "$WORK/shop/." "$ROOT/"
rm -rf "$WORK"

echo ">> 6/6 Selesai. Langkah berikutnya:"
echo "   git add -A && git commit -m 'feat: laravel + aimeos skeleton' && git push"
