# Decidoo — 30 Büyükşehir Pilot Kapsamı

Decidoo'nun ilk coğrafi pilotu Türkiye'deki 30 büyükşehir belediyesi ve bağlı ilçeleridir.

## Teknik kaynak
- API: `GET /v1/regions/pilot`
- Canonical catalog: `backend/src/pilot-regions.ts`
- İlçe listeleri ve şehir adları: Türkiye Belediyeler Birliği ve resmî belediye/ilçe kaynaklarıyla doğrulanmalıdır.
- Reference: https://www.tbb.gov.tr/tr/buyuksehir-belediyeleri

## Veri doğruluğu politikası
Coğrafi kapsam, o şehirde restoran veya menü verisinin mevcut olduğu anlamına gelmez. Bütün şehirler başlangıçta `NOT_COLLECTED` durumundadır. Gerçek işletme ve menü verileri kaynak URL'si, kontrol tarihi, fiyat doğrulaması ve alerjen teyidiyle toplanır. İçe aktarılan işletmeler `PENDING_APPROVAL` ve `isVerified=false` kalır; yönetici incelemesi olmadan aktif önerilere girmez.

## Sonraki veri aşaması
1. Şehir/ilçe kapsamını doğrula.
2. Her şehirde işletme adaylarını resmî ve güvenilir kaynaklardan keşfet.
3. İşletme kimliğini ve adresini doğrula.
4. Menü ve fiyatları işletme tarafından onaylanan kaynaklardan al.
5. Alerjen ve içerik bilgilerini teyit et.
6. Kontrollü katalog içe aktarımı ve yönetici onayı uygula.
