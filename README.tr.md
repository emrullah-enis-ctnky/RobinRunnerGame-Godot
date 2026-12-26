<p align="center">
  <a href="README.md">🇬🇧 English</a> •
  <b>🇹🇷 Türkçe</b> •
  <a href="README.de.md">🇩🇪 Deutsch</a>
</p>

# RobinRunner

[![Engine](https://img.shields.io/badge/Engine-Godot%204.x-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org)
[![Renderer](https://img.shields.io/badge/Renderer-GL%20Compatibility-green)](https://docs.godotengine.org)
[![Platform](https://img.shields.io/badge/Platform-Desktop%20%7C%20Web%20%7C%20Android-orange)](https://godotengine.org)
[![Play Online](https://img.shields.io/badge/Taray%C4%B1c%C4%B1da%20Oyna-GitHub%20Pages-2ea44f?logo=githubpages&logoColor=white)](https://emrullah-enis-ctnky.github.io/RobinRunnerGame-Godot/)
[![License: MIT](https://img.shields.io/badge/Lisans-MIT-yellow.svg)](LICENSE)

**RobinRunner**, **Godot Engine 4** ile geliştirilmiş aksiyon dolu, stilize bir 3D sonsuz koşu (endless runner) oyunudur. Dinamik 24 saatlik bir gökyüzü altında sık ormanlar, kayalık kanyonlar, okçu kampları ve dere köprüleri boyunca bir orman okçusu olarak koşun. Yalnızca engellerden kaçılan pasif koşu oyunlarından farklı olarak RobinRunner, yüksek hızlı 3 şeritli platform mekaniğini aktif okçulukla birleştirir: normal ve alevli okları sadağınızda toplayın, koşarken ateş ederek ağaçları yakın, merdiven barikatlarını devirin ve okçuluk hedeflerini on ikiden vurup yıldız sikke kombolarıyla skor çarpanları kazanın.

> **Tarayıcıda Oyna (Web Sürümü):** [https://emrullah-enis-ctnky.github.io/RobinRunnerGame-Godot/](https://emrullah-enis-ctnky.github.io/RobinRunnerGame-Godot/)

---

## Ekran Görüntüleri ve Oynanış

![RobinRunner Oynanış](docs/media/gameplay.gif)

| Oynanış ve HUD | Başlangıç Geri Sayımı | Oyun Sonu Arayüzü |
| :---: | :---: | :---: |
| ![Oynanış](docs/media/gameplay.png) | ![Geri Sayım](docs/media/countdown.png) | ![Oyun Sonu](docs/media/game-over.png) |

**Tam Oynanış Videosu (720p H.264, Sesli):** [`docs/media/gameplay.mp4` dosyasını izle / indir](docs/media/gameplay.mp4)

---

## Öne Çıkan Özellikler

- **Akıcı 3 Şeritli Hareket:** Hızlı şerit geçişleri (Sol, Orta, Sağ), tepkisel zıplama yayları, havada hızlı iniş (fast-fall) ve üst geçit kemerlerinin altından eğilme/kayma.
- **Aktif Okçuluk Sistemi:** Normal ve alevli okları sadağınıza toplayıp koşarken düz hat üzerinde ateş edin. Oklar mesafeye göre isabet halkasıyla hedeflere saplanır (`100` tam isabetten `20` dış halkaya, üst üste saplanan oklar fiziksel olarak ayrılır), merdiven barikatlarını tabanından devirir, yüksek yapılara saplanır ve alevli oklar ölümcül ağaçları yakıp kül eder.
- **Katmanlı Engeller ve Kademeli Hasar Kuralı:** Ağaçlar ve merdiven barikatları tek temasta ölümcüldür; devrik kütükler, kayalar, taşlar, çitler ve üst kemerler ilk temasta okçuyu sendeletir, 5 saniyelik kırmızı nabızlı hasar penceresi açar ve geçici `-%20` skor cezası uygular. Bu süreyi atlatmak okçuyu iyileştirir; pencere içindeki ikinci temas koşuyu sonlandırır.
- **Yıldız Sikkeler, Kombolar ve Canlı Skor:** Özel düşük poligonlu dönen yıldız sikkeler açık şeritlerde ve engellerin üzerinde zıplama yayları halinde belirir. Art arda toplanan sikkeler her 10 sikkede `+10%` skor artışı (`%10`, `%20`, ...) sağlayan bir kombo zinciri oluşturur.
- **Kavisli Yaşayan Dünya ve 24 Saatlik Gece/Gündüz Döngüsü:** Her koşu rastgele bir gün saatinde başlar; hareketli bulutlar, güneş ve ay, parlayan gece yıldızları, dinamik yönlü ışık ve ufuk sisi bulunur. Havuzlanan (pooled) parkur parçaları biyoma uygun çevre dekorları ve kavisli ufuk gölgelendiricisiyle (curved-world shader) akar.
- **Orman Kâşifi Defteri Arayüzü ve Çoklu Dil:** Ahşap çerçeveli parşömen menüler, 3-2-1 başlangıç geri sayımı, Duraklatma ve Oyun Sonu ekranları, Müzik/SFX ses kaydırıcıları, yeniden atanabilir kontroller ve canlı **English / Türkçe / Deutsch** dil desteği.
- **Çoklu Platform ve Mobil Dikey Mod:** Desktop (Linux, Windows), Web (HTML5/WebAssembly) ve Android için optimize edilmiştir. Android'de dikey portre kamera, dokunmatik kaydırma/çift dokunma kontrolleri, çentik uyumlu HUD ve RAM tabanlı sıfır-tahsisatlı nesne havuzu (`WorldObjectPool`) içerir.

---

## Kontroller

### Masaüstü / Web
*(Tüm tuşlar **Ayarlar → Kontroller** menüsünden özelleştirilebilir veya sıfırlanabilir.)*

| Eylem | Birincil Tuş | İkincil Tuş |
| :--- | :--- | :--- |
| **Sola Geç** | `A` | `Sol Ok` |
| **Sağa Geç** | `D` | `Sağ Ok` |
| **Zıpla** | `Space` / `W` | `Yukarı Ok` |
| **Eğil / Hızlı İn** | `S` | `Aşağı Ok` |
| **Ok At** | `F` | `Sol Fare Tıkı` |
| **Duraklat / Devam Et** | `Escape` | `P` |

### Mobil (Android Dikey Mod)

| Eylem | Dokunmatik Hareket |
| :--- | :--- |
| **Şerit Değiştir** | Sola / Sağa Kaydır |
| **Zıpla** | Yukarı Kaydır |
| **Eğil / Havada Hızlı İn** | Aşağı Kaydır |
| **Ok At** | Çift Dokun |
| **Duraklat** | Sağ Üst Duraklatma Düğmesi |

---

## Kurulum ve Çalıştırma

### Gereksinimler
- [Godot Engine 4.x](https://godotengine.org/download) (Standart sürüm, 4.8+ önerilir)
- Git

### Projeyi Çalıştırma
```bash
git clone https://github.com/emrullah-enis-ctnky/RobinRunnerGame-Godot.git
cd RobinRunnerGame-Godot
```
Godot Engine'i açıp **Import** ile `project.godot` dosyasını seçin ve `F5` ile çalıştırın.

---

## Otomatik Derleme ve Sürümler (GitHub Actions)

Depoda `.github/workflows/` altında iki GitHub Actions iş akışı bulunur:

- **`ci-tests.yml` (`CI - Unit Tests`):** `main` dalına yapılan her push ve pull request'te 12 headless birim testinin tamamını çalıştırır.
- **`release.yml` (`Build & Release`):** Bir sürüm etiketi (`v*`, ör. `git tag v0.2.0 && git push origin v0.2.0`) gönderildiğinde veya **Actions** sekmesinden manuel tetiklendiğinde testleri çalıştırır, **Linux**, **Windows**, **Web** ve **Android (APK)** sürümlerini derler, Web sürümünü `gh-pages` dalına yayınlar ve tüm dosyaları **GitHub Release** olarak paylaşır.

### Opsiyonel Android Release İmzalama (GitHub Secrets)
Varsayılan olarak herhangi bir secret eklenmediğinde workflow geçici debug anahtarıyla **`RobinRunner-Android-debug.apk`** üretir (kişisel keystore dosyanız bilgisayarınızdan hiç çıkmaz). İleride imzalı **Release APK** (`RobinRunner-Android-release.apk`) üretmek için **Settings → Secrets and variables → Actions** altına şu 3 secret'ı eklemeniz yeterlidir:

| Secret Adı | Değer |
| :--- | :--- |
| `ANDROID_KEYSTORE_BASE64` | Base64 kodlu `.keystore` / `.jks` dosyası (`base64 -w 0 release.keystore`) |
| `ANDROID_KEYSTORE_USER` | Keystore içindeki key alias |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore şifresi |

---

## Lisans ve Katkılar

- **3D Modeller:** [Kenney Mini-Forest Pack](https://kenney.nl/assets/mini-forest) ([CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)) ve özel yıldız sikke modeli (`coin-star.glb`)
- **Ses ve Müzik:** [Pixabay](https://pixabay.com/) ([Pixabay İçerik Lisansı](https://pixabay.com/service/license-summary/))
- **Lisans:** [MIT Lisansı](LICENSE)
