# StillDrop — Proje Durumu (Agent State)

> Bu dosya, geliştirmeye yardım eden AI ajanının **kalıcı durum notudur**. Her çalışma oturumunun sonunda güncellenir.
> Son güncelleme: **2026-12-25**

## Özet

| Alan | Durum |
|---|---|
| Oyun | **StillDrop** — sakin, 40+ yaş hedefli klasik blok bulmaca (Lentis Games) |
| Motor | Godot **4.8** (Mobile renderer), dikey `720×1280` |
| Proje klasörü | `GlassTetris/` |
| Paket adı | `com.lentisgames.stilldrop`, sürüm `1.0.0` (code 1) |
| Backend | Supabase (`zemwywzmwyhubdvudqaz`): anonim giriş + `players` / `scores` tabloları, RPC: `set_nickname`, `get_leaderboard`. Şema: `supabase/migrations/` |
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
| `scripts/leaderboard_client.gd` | Anonim Supabase oturumu (token yenileme), isim, oyun sonucu gönderimi + çevrimdışı kuyruk, sıralama |
| `scripts/sound_fx.gd` | Prosedürel SFX + opsiyonel müzik (`assets/audio/music.*`) |
| `shaders/glass_bg.gdshader` | Hareketli bokeh arka plan, 4 tema |
| `assets/game_theme.tres` | Global tema; font **Nunito ExtraBold** (`wght=800`) |

## Oyun kuralları (güncel)

- Günlük oyun süresi: **30 dk** (Pro: 60 dk). Süre dolunca mevcut el biter, sonra "Mola Zamanı".
- Sıralama: **anında açık**; 10 dk ve 33 dk kuralları **kaldırıldı** (günlük 30 dk oyun sınırı zaten var).
- **Her oyunun** sonucu sunucuya ayrı satır olarak gider; sunucu oyuncu başına **en iyi skoru**, **güncel isimle** gösterir. Günler **İstanbul saatine** göre.
- Oyun Bitti penceresi: bugünün ilk 10'u + ilk 10 dışındaysan kendi sıran.
- İsim: sunucuda **benzersiz** (büyük/küçük harf duyarsız), 3–18 karakter. İlk açılışta isim seçme ekranı.
- Kimlik kurtarma **yok** (karar): uygulama silinirse yeni hesap oluşur.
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
13. **Skor/kimlik yeniden tasarımı (2026-12-25):** eski `leaderboard_scores` + doğrulamasız RPC'ler silindi; Anonymous Auth, `players`/`scores`, RLS, SECURITY INVOKER fonksiyonlar, ekleme tetikleyicisi (sahte oyuncu/tarih yok sayılır, mantıksız skor ve 5 sn hız sınırı reddedilir). 16/16 SQL testi geçti, Supabase güvenlik uyarıları 6 → 0. İstemci: oturum + token yenileme, çevrimdışı kuyruk, isim seçme ekranı, "bu isim alınmış" uyarısı, kendi sıram satırı.

## Açık işler / sıradaki adımlar

- [x] **Supabase anonim giriş açıldı ve doğrulandı (2026-12-25).** Gerçek cihazda ilk oyun/skor düşüşü test edilecek.
- [ ] Anonim kullanıcı temizliği: Supabase anonim kullanıcıları otomatik silmez. **Skoru olmayan** eski anonim kullanıcıları periyodik silmek düşünülebilir (skoru olanları silmek sıralamayı da siler).
- [ ] **Play Console:** kimlik onayı → satıcı statüsü → telefon doğrulama → *Create app* → Internal testing'e `.aab` yükleme.
- [ ] `PRIVACY_POLICY.md` içindeki `[CONTACT_EMAIL]` doldurulup herkese açık bir URL'de yayınlanmalı.
- [ ] **Müzik:** `GlassTetris/assets/audio/music.ogg` eklenmeli (altyapı hazır, dosya yok).
- [ ] **Supabase:** (tamamlandı — bkz. madde 13)
- [ ] Gerçek telefonda test: dar ekran yerleşimi, jestler, çevrimiçi ilk 10 listesi.
- [ ] Yeni `.aab` export (kimlik değişikliği sonrası; eski APK'lar artık skor gönderemez).

## Doğrulama nasıl yapılır

Godot sistemde: `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`

```powershell
# İçe aktarma / script hataları
godot --headless --path GlassTetris --import
# UI smoke test + ekran görüntüleri (docs/tools/ui_smoke_test.gd içindeki talimatlara bakın)
```

Son smoke test: **SMOKE_OK** (isim seçme, menü, ayarlar, kurallar, devam, oyun sonu, ana menü; çevrimdışı kuyrukta 1 oyun). Ekran görüntüleri: [`screenshots/`](screenshots/).

Veritabanı testleri: [`../supabase/tests/identity_scores_test.sql`](../supabase/tests/identity_scores_test.sql) — tek işlem içinde çalışır, sonucu hata mesajıyla raporlayıp her şeyi geri alır. Son çalışma: **16/16**.

## Bilinen notlar

- Ajan sandbox'ında internet yok; sıralama yalnızca "alınamadı" durumunda test edilebildi.
- `.godot/` ve Android build şablonu depoda değil; yeni makinede **Project → Install Android Build Template** gerekir.
- Keystore şifresi yalnızca `GlassTetris/.godot/export_credentials.cfg` içinde (git dışı). Keystore dosyasını ayrıca yedekleyin.
