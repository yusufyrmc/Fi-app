# FişApp 🧾💰

**FişApp**, kullanıcının telefon kamerasından veya galeriden yüklediği fiş fotoğrafını **Yapay Zeka API'sine (Google Gemini Vision AI)** gönderip; **mağaza adını, tarihi, harcama kategorisini ve toplam tutarı otomatik olarak ayıklayan**, kullanıcının dilerse **fiş tutarını klavyeden elle girebilmesini**, verilerin **Supabase Bulut Veritabanı** üzerinde uçtan uca güvenle saklanmasını sağlayan modern finans asistanıdır.

---

## ⚡ Supabase Bulut Altyapısı & Güvenlik

FişApp, kullanıcı giriş bilgileri ve harcama geçmişini güvenle saklamak için **Supabase (PostgreSQL + Auth + RLS)** altyapısını kullanır:

### 1. 🔐 Supabase Authentication (Kullanıcı Güvenliği)
- **Proje Referansı:** `hgiyuieqbsgnjovycvve`
- **Proje URL:** `https://hgiyuieqbsgnjovycvve.supabase.co`
- **E-posta & Şifre ile Kayıt/Giriş:** Tüm şifreler Supabase Auth servisinde bcrypt ile hash'lenerek saklanır.
- **Şifre Sıfırlama:** Kullanıcının e-posta adresine güvenli şifre sıfırlama bağlantısı gönderilir.
- **Kalıcı Oturum:** Supabase oturumu yerel önbellekle senkronize çalışır; uygulama her açıldığında oturum korunur.
- **Demo / Çevrimdışı Mod:** İnternetsiz veya test durumlarında tek tıkla Demo girişi desteklenir.

### 2. 🛡️ Harcama Geçmişi & RLS (Row Level Security)
- Veritabanındaki `public.expenses`, `public.user_profiles` ve `public.savings_goals` tablolarında **Row Level Security (RLS)** aktiftir.
- **Sıfır Veri Sızıntısı:** Hiçbir kullanıcı başka bir kullanıcının harcamasını, fiş fotoğrafını veya bütçesini göremez (`auth.uid() = user_id`).
- **İki Yönlü Senkronizasyon:** Uygulama harcamaları anında gösterir (optimistic UI), Supabase'e kaydeder ve çevrimdışı durumda yerel SQLite/Preferences önbelleğinde tutar.

---

## 📋 Supabase SQL Şeması Kurulumu

Supabase Dashboard'unuzda SQL Editor alanına gidip aşağıdaki dosyadaki SQL kodlarını çalıştırmanız yeterlidir:
👉 [supabase_schema.sql](file:///c:/flutter_projects/fisapp/supabase_schema.sql)

Oluşturulan tablolar:
- `user_profiles` (Kullanıcı adı, e-posta, aylık hedef bütçe)
- `expenses` (Harcama başlığı, mağaza, tutar, tarih, kategori, ödeme türü, fiş bilgisi, notlar)
- `savings_goals` (Tasarruf hedefleri ve birikim tutarları)

---

## 🤖 Yapay Zeka (AI) Fiş Analiz Motoru & Klavye Girişi

1. **Kamera & Galeri Yükleme:** Fiş fotoğrafı doğrudan çekilir veya galeriden seçilir.
2. **Yapay Zeka API'sine Gönderim:** Google Gemini Vision AI fiş üzerindeki mağaza adı, tarih, kategori ve tutarı otomatik ayıklar.
3. **Klavyeden İsteğe Bağlı Düzenleme:** Yapay zekanın bulduğu tutar, formda klavye ile anında değiştirilebilir (`+10₺`, `+50₺`, `Temizle`, `Yuvarla` butonları mevcuttur).
4. **Fotoğrafsız Hızlı Giriş:** Dileyen kullanıcılar fotoğraf çekmeden doğrudan "Klavyeden Tutar Gir" butonuyla gider kaydedebilir.

---

## 🎨 Tasarım & Renk Paleti: Modern Finans Mavisi & Yeşili

| Renk İsmi | Hex Kodu | Kullanım Alanı |
|---|---|---|
| **Finans Mavisi (Royal/Deep)** | `#1E3A8A` / `#2563EB` | Ana marka rengi, logolar, butonlar, hero gradyanlar |
| **Finans Yeşili (Emerald & Mint)** | `#059669` / `#10B981` | Tasarruf vaatleri, kısıntı rozetleri, onay durumları |
| **Koyu Gece Mavisi (Navy)** | `#0F172A` / `#1E293B` | Tipografi, koyu tema kartları ve derinlik |
| **Açık Slate Zemin** | `#F8FAFC` / `#EFF6FF` | Ferah, modern ve göz yormayan kart zeminleri |

---

## 📊 Dashboard (Ana Panel) & Özellikler

- **3'lü KPI Kartları:** 📅 Bugün, 🗓️ Bu Hafta, 📆 Bu Ay harcamalarını tek bakışta gösterir.
- **Büyük Finans Hero Kartı:** Seçilen periyodun toplam gideri, günlük harcama hızı (₺/gün) ve % değişim oranı.
- **Yapay Zeka Tasarruf Koçu:** *"Dışarıda yemeyi haftada 2 gün azaltarak ayda 3.200 TL tasarruf vaadi"* gibi somut kısıntı önerileri sunar.
- **Bulut Durum Rozeti:** Dashboard üst çubuğunda "☁️ Bulut Aktif" ibaresiyle gerçek zamanlı Supabase bağlantısını gösterir.

---

## 🛠️ Proje Dizin Yapısı

```
lib/
├── config/
│   └── supabase_config.dart           # Supabase URL, Anon Key ve istemci yapılandırması
├── main.dart                          # Supabase başlatma, Auth kontrolü ve FişApp ana widget'ı
├── models/
│   ├── user_model.dart                # Kullanıcı modeli (id, ad soyad, email, baş harfler)
│   ├── expense_category.dart          # 9 Finansal kategori, renkler, ikonlar ve tasarruf tüyoları
│   ├── expense_item.dart              # Harcama modeli (tutar, mağaza, fiş bilgisi, tarih)
│   ├── savings_advice.dart            # Tasarruf vaadi modeli (başlık, vaat, tasarruf tutarı)
│   └── savings_goal.dart              # Kumbara ve tasarruf hedefleri modeli
├── screens/
│   ├── auth_screen.dart               # Supabase ile korunan Giriş & Kayıt ekranı
│   ├── home_screen.dart               # FişApp Dashboard ana paneli (Bulut senkronizasyonlu)
│   ├── receipt_scanner_screen.dart    # Yapay Zeka ile Fiş Tarama & Klavyeden Tutar Girişi
│   ├── manual_expense_screen.dart     # Ergonomik klavyeden tutar ve gider ekleme ekranı
│   ├── analytics_screen.dart          # Günlük/Haftalık/Aylık raporlar ve çubuk/pasta grafikleri
│   ├── savings_coach_screen.dart      # Akıllı tasarruf koçu, vaatler ve gelecek simülasyonu
│   └── receipt_history_screen.dart    # Arama, filtreleme ve detaylı fiş geçmişi
├── services/
│   ├── supabase_auth_service.dart     # Supabase kullanıcı kayıt, giriş, çıkış ve şifre sıfırlama
│   ├── supabase_db_service.dart       # Supabase harcama geçmişi sorgulama, ekleme, silme ve RLS
│   ├── ai_receipt_service.dart        # Google Gemini Vision API Fiş OCR & Analiz Servisi
│   ├── analytics_service.dart         # Dönemsel toplamlar, ortalamalar ve trend hesaplamaları
│   ├── mock_data_service.dart         # Gerçekçi 16+ adet örnek Türk fiş ve harcama verisi
│   ├── receipt_scanner_service.dart   # Kamera/Galeri seçici, regex OCR fiş ayrıştırma motoru
│   ├── savings_coach_service.dart     # Kategori analizine dayalı dinamik tasarruf vaatleri motoru
│   └── storage_service.dart           # SharedPreferences ile çevrimdışı yerel önbellekleme
└── theme/
    └── app_theme.dart                 # Modern Finans Mavisi & Zümrüt Yeşili teması
```

---

## 🚀 Çalıştırma

Projeyi çalıştırmak için:

```bash
cd c:\flutter_projects\fisapp
flutter pub get
flutter run
```
