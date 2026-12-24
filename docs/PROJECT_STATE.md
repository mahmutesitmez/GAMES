# StillDrop — Proje Durumu (Agent State)

> Bu dosya, geliştirmeye yardım eden AI ajanının **kalıcı durum notudur**. Her çalışma oturumunun sonunda güncellenir.
> Son güncelleme: **2026-12-24**

## Özet

| Alan | Durum |
|---|---|
| Oyun | **StillDrop** — sakin, 40+ yaş hedefli klasik blok bulmaca (Lentis Games) |
| Motor | Godot **4.8** (Mobile renderer), dikey `720×1280` |
| Proje klasörü | `GlassTetris/` |
| Paket adı | `com.lentisgames.stilldrop`, sürüm `1.0.0` (code 1) |
| Backend | Supabase RPC: `submit_stilldrop_score`, `get_stilldrop_leaderboard` |
| Git | `https://github.com/mahmutesitmez/GAMES.git` (`master`) |
| Play Store | Geliştirici hesabı **kimlik doğrulaması bekleniyor**; `.aab` + keystore + gizlilik politikası hazır |

## Mimari (dosyalar)

| Dosya | Görev |
|---|---|
| `scenes/main.tscn` | Tek sahne: HUD, tahta, tüm overlay'ler |
| `scripts/main.gd` | UI akışı, menü, ayarlar, geçişler, sıralama UI, oyun sonu |
| `scripts/tetris_board.gd` | Oyun mantığı + tahta/blok çizimi (`draw_arcade_block`) |
| `scripts/tetromino_data.gd` | Parça şekilleri, SRS kick'ler, 4 renk paleti |
| `scripts/piece_preview.gd` | SAKLA / SIRADAKİ önizlemeleri |
| `scripts/daily_ring.gd` | Günlük süre halkası (30 dk = tam) |
| `scripts/stats_manager.gd` | Günlük/haftalık/aylık skor + süre, limitler |
| `scripts/leaderboard_client.gd` | Kimlik (`player_id`, takma ad) + Supabase istekleri |
| `scripts/sound_fx.gd` | Prosedürel SFX + opsiyonel müzik (`assets/audio/music.*`) |
| `shaders/glass_bg.gdshader` | Hareketli bokeh arka plan, 4 tema |
| `assets/game_theme.tres` | Global tema; font **Nunito ExtraBold** (`wght=800`) |

## Oyun kuralları (güncel)

- Günlük oyun süresi: **30 dk** (Pro: 60 dk). Süre dolunca mevcut el biter, sonra "Mola Zamanı".
- Sıralama: **anında açık** (10 dk alt sınırı kaldırıldı).
- Sıralamaya gönderilen skor: **günün ilk 33 dakikasındaki en iyi skor** (`daily_ranked_best`).
- Her oyun sonunda skor gönderilir, **gönderim bitince** liste çekilir; Oyun Bitti penceresinde **bugünün ilk 10'u** gösterilir.
- Puanlama: 100/300/500/800 × seviye, B2B ×1,5, kombo +50×kombo×seviye, soft +1 / hard +2.

## Tamamlanan işler (kronolojik)

1. Ertesi gün skor görünmeme hatası (dönem yenileme) düzeltildi.
2. UI büyütme (40+ okunabilirlik), takma ad alanı belirginleştirildi.
3. 4 blok paleti + 4 arka plan teması, ayarlardan seçilebilir.
4. Özel logo (SVG amblem + `STILL`/`DROP` yazısı), kurallar ekranı, `?` erişimi.
5. Play Store hazırlığı: export ayarları (`.aab`, izin temizliği), adaptive ikonlar, `PRIVACY_POLICY.md`, release keystore (`C:\Users\mahmu\stilldrop-release.jks`, **depoda değil**).
6. 10 dk sıralama sınırı kaldırıldı.
7. Faz 1 görsel: canlı shader, 3D seramik bloklar, özel tema, açılış kartı, podyum sıralama kartları, mikro animasyonlar; nokta ızgara; klasik sıkı blok aralığı.
8. **Faz 2 yapısal oyunlaştırma:** araç çubuğu kaldırıldı (☰ · skor · ⏸), SAKLA/SIRADAKİ yan cepler, günlük süre halkası, döşemeli oyun menüsü, ikonlu ayar döşemeleri, 3 sekmeli görsel kurallar, açılış/kapanış geçişleri, skor sayacı + rekor rozeti, buton basma tepkisi, müzik altyapısı.
9. Font hatası: Fredoka `ş` harfini bozuyordu → **Nunito**'ya geçildi.
10. Yan ceplerle tahta çerçevesinin çakışması düzeltildi.
11. Git: 100 MB üstü build dosyaları reddediliyordu → `.gitignore` eklendi, `android/`, `builds/`, `.godot/` (keystore şifresi içeren `export_credentials.cfg` dahil) takipten çıkarıldı.
12. Oyun sonunda ilk 10 sıralaması.

## Açık işler / sıradaki adımlar

- [ ] **Play Console:** kimlik onayı → satıcı statüsü → telefon doğrulama → *Create app* → Internal testing'e `.aab` yükleme.
- [ ] `PRIVACY_POLICY.md` içindeki `[CONTACT_EMAIL]` doldurulup herkese açık bir URL'de yayınlanmalı.
- [ ] **Müzik:** `GlassTetris/assets/audio/music.ogg` eklenmeli (altyapı hazır, dosya yok).
- [ ] **Supabase:** RPC'lerde eski `>= 600 sn` filtresi varsa kaldırılmalı; satırlar `player_id` döndürürse "(Sen)" eşleşmesi kesinleşir (şu an takma ada da bakıyor).
- [ ] Gerçek telefonda test: dar ekran yerleşimi, jestler, çevrimiçi ilk 10 listesi.
- [ ] Karar bekleyen: 33 dk kuralı kalsın mı, yoksa her oyunun skoru mu sayılsın?
- [ ] Yeni `.aab` export (Faz 2 sonrası).

## Doğrulama nasıl yapılır

Godot sistemde: `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`

```powershell
# İçe aktarma / script hataları
godot --headless --path GlassTetris --import
# UI smoke test + ekran görüntüleri (docs/tools/ui_smoke_test.gd içindeki talimatlara bakın)
```

Son smoke test: **SMOKE_OK** (menü, ayarlar, kurallar, devam, oyun sonu, ana menü akışları). Ekran görüntüleri: [`screenshots/`](screenshots/).

## Bilinen notlar

- Ajan sandbox'ında internet yok; sıralama yalnızca "alınamadı" durumunda test edilebildi.
- `.godot/` ve Android build şablonu depoda değil; yeni makinede **Project → Install Android Build Template** gerekir.
- Keystore şifresi yalnızca `GlassTetris/.godot/export_credentials.cfg` içinde (git dışı). Keystore dosyasını ayrıca yedekleyin.
