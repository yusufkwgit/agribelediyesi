/// Kurmancî (Latin alfabesi) çeviriler.
///
/// Solda ekrandaki Türkçe metin, sağda Kürtçesi yazar. Düzeltirken yalnızca
/// sağdaki değiştirilir; `{sayi}` gibi süslü parantezli alanlar aynen kalır.
/// Burada bulunmayan metin uygulamada Türkçe görünür.
///
/// KVKK metinleri ile resmî ad ve unvanlar bilerek eklenmemiştir.
const Map<String, String> kurmanjiTexts = {
  // Alt menü
  'Ana Sayfa': 'Destpêk',
  'Beyaz Masa': 'Maseya Spî',
  'QR Okut': 'QR Bixwîne',
  'Şehir': 'Bajar',
  'Profil': 'Profîl',

  // Ortak
  'Ara': 'Lê bigere',
  'Geri': 'Vegere',
  'Tekrar denemek için dokunun.': 'Ji bo ceribandina dubare pê lê bikin.',
  'Harita açılamadı.': 'Nexşe venebû.',
  '{numara} numarası aranamadı.': 'Telefonî {numara} nehat kirin.',

  // Ana Sayfa
  'Vatandaş Hizmet Portalı': 'Portala Xizmeta Hemwelatiyan',
  'Açık temaya geç': 'Derbasî dirûvê ronî bibe',
  'Koyu temaya geç': 'Derbasî dirûvê tarî bibe',
  'Bildirimler': 'Agahdarî',
  '{sayi} okunmamış bildirim': '{sayi} agahdariyên nexwendî',
  'Hizmet, fatura veya duyuru ara...': 'Li xizmet û daxuyaniyan bigere...',
  'Gün doğumunda Ağrı Dağı manzarası':
      'Dîmena Çiyayê Agirî di hilatina rojê de',
  '7/24 Beyaz Masa': '7/24 Maseya Spî',
  'Ağrı İçin Kesintisiz Hizmet': 'Ji Bo Agiriyê Xizmeta Bênavber',
  'Talep, öneri ve arıza bildirimlerinizi doğrudan iletin.':
      'Daxwaz, pêşniyar û agahiyên xwe yên li ser xirabûnan rasterast '
          'bişînin.',
  "Alo 153'ü Ara": 'Telefonî Alo 153 Bike',
  'Talep Bildir': 'Daxwazê Bişîne',
  '{ad}, makam odasında': '{ad}, li odeya meqamê',
  'Özgeçmişi Oku': 'Jînenîgariyê Bixwîne',
  'Haberi Oku': 'Nûçeyê Bixwîne',
  'E-Belediye İşlemleri': 'Karên E-Şaredariyê',
  'Tümünü Gör': 'Hemûyan Bibîne',
  'E-Belediye': 'E-Şaredarî',
  'Başvuru Rehberi': 'Rêbera Serlêdanê',
  'Otobüs Hatları': 'Xetên Otobusê',
  // Dar karttadır; tek kelimesi 11 harfi geçerse ortasından bölünür.
  'Nöbetçi Eczane': 'Dermanxane (Nobedar)',
  'İhale İlanları': 'Îlanên Îhaleyê',
  'Haberler': 'Nûçe',
  'Altyapı': 'Binesazî',
  'Vergi': 'Bac',
  'İmar': 'Avadanî',
  'İhale': 'Îhale',
  'Güncel Duyurular': 'Daxuyaniyên Nû',
  'Arşiv': 'Arşîv',
  'Duyurular yüklenemedi.': 'Daxuyanî nehatin barkirin.',
  'Henüz duyuru bulunmuyor.': 'Hêj daxuyanî tune ye.',
  'Belediye Santral & Su Arıza': 'Santrala Şaredariyê & Xirabûna Avê',
  'Belediye santralini ara': 'Telefonî santrala şaredariyê bike',
  'Rakamlarla Belediyemiz': 'Şaredariya Me bi Hejmaran',
  'Araç Filosu': 'Fîloya Wesayîtan',
  'Yeşil Alan': 'Qada Kesk',
  'Ulaşım Aracı': 'Wesayîta Veguhastinê',

  // Nöbetçi Eczaneler
  'Nöbetçi Eczaneler': 'Dermanxaneyên Nobedar',
  'Merkez ve İlçeler': 'Navend û Navçe',
  'Merkez': 'Navend',
  '{saat} Nöbetçi': 'Nobedar {saat}',
  '{ilce} için nöbetçi eczane bilgisi bulunmuyor.':
      'Ji bo {ilce} agahiya dermanxaneya nobedar tune ye.',
  'Nöbetçi eczaneler yüklenemedi.': 'Dermanxaneyên nobedar nehatin barkirin.',
  'Açık': 'Vekirî',
  'Yol Tarifi': 'Rê Nîşan Bide',
  'Eczaneyi Ara': 'Telefon Bike',

  // Beyaz Masa
  'Talep & Şikayet': 'Daxwaz & Gilî',
  'Su Arıza': 'Xirabûna Avê',
  'Kesinti & Bakım': 'Qutbûn & Lênêrîn',
  "Can güvenliğini ilgilendiren acil durumlarda 112'yi arayın.":
      'Di rewşên awarte yên xetereya jiyanê de telefonî 112 bikin.',
  'Yeni Talep Oluştur': 'Daxwazeke Nû Çêke',
  'Taleplerim': 'Daxwazên Min',
  'Hesabınızla gönderdiğiniz talepler. Giriş yapmadan gönderdiklerinizi '
          'takip koduyla sorgulayabilirsiniz.':
      'Daxwazên ku we bi hesabê xwe şandine. Hûn dikarin yên ku we bêyî '
          'têketinê şandine bi koda şopandinê bipirsin.',
  'Talepleriniz bu cihazda izlenir. Giriş yaparsanız yeni talepleriniz '
          'hesabınızda saklanır.':
      'Daxwazên we li ser vê amûrê tên şopandin. Heke hûn têkevin, daxwazên '
          'we yên nû di hesabê we de tên parastin.',
  'Henüz talebiniz bulunmuyor.': 'Hêj daxwaza we tune ye.',
  'Talepleriniz yüklenemedi.': 'Daxwazên we nehatin barkirin.',
  'Takip Koduyla Sorgula': 'Bi Koda Şopandinê Bipirse',
  'Takip kodunu yazın.': 'Koda şopandinê binivîsin.',
  'Sorgula': 'Bipirse',

  // Beyaz Masa: konu ve durum
  'Su ve Kanalizasyon': 'Av û Kanalîzasyon',
  'Yol ve Kaldırım': 'Rê û Peyarê',
  'Temizlik ve Çöp': 'Paqijî û Çop',
  'Aydınlatma': 'Ronîkirin',
  'Park ve Bahçe': 'Park û Baxçe',
  'Ulaşım': 'Veguhastin',
  'Diğer': 'Yên Din',
  'Alındı': 'Hat wergirtin',
  'İnceleniyor': 'Tê nirxandin',
  'Çözüldü': 'Çareser bû',
  'Reddedildi': 'Hat redkirin',

  // Beyaz Masa: yeni talep
  'Yeni Talep': 'Daxwaza Nû',
  'Konu': 'Mijar',
  'Konu seçin': 'Mijarê hilbijêrin',
  'Konu seçin.': 'Mijarê hilbijêrin.',
  'Mahalle': 'Tax',
  'Mahalle seçin': 'Taxê hilbijêrin',
  'Mahalle seçin.': 'Taxê hilbijêrin.',
  'Konum tarifi (isteğe bağlı)': 'Danasîna cih (ne mecbûrî ye)',
  'Cadde, sokak veya yakın bir nokta': 'Cade, kolan an cihekî nêzîk',
  'İlçe, mahalle veya yakın bir nokta yazın.':
      'Navçe, tax an cihekî nêzîk binivîsin.',
  'Açıklama': 'Danasîn',
  'Talebinizi kısaca anlatın': 'Daxwaza xwe bi kurtî vebêjin',
  'En az {sayi} karakter yazın.': 'Herî kêm {sayi} tîpan binivîsin.',
  'Fotoğraf (isteğe bağlı, en fazla {sayi})':
      'Wêne (ne mecbûrî ye, herî zêde {sayi})',
  'Video (isteğe bağlı)': 'Vîdyo (ne mecbûrî ye)',
  'Telefon': 'Telefon',
  'Geçerli bir telefon numarası girin.':
      'Hejmareke telefonê ya derbasdar binivîsin.',
  'Ad soyad (isteğe bağlı)': 'Nav û paşnav (ne mecbûrî ye)',
  'Video yükleniyor. Bağlantınıza göre birkaç dakika sürebilir, uygulamayı '
          'kapatmayın.':
      'Vîdyo tê barkirin. Li gorî girêdana we dibe ku çend deqeyan bidome, '
          'sepanê negirin.',
  'Gönderiliyor...': 'Tê şandin...',
  'Talebi Gönder': 'Daxwazê Bişîne',
  'Talebiniz alındı. Takip kodunuz: {kod}':
      'Daxwaza we hat wergirtin. Koda we ya şopandinê: {kod}',

  // Beyaz Masa: fotoğraf ve video
  'En fazla {sayi} fotoğraf eklenebilir. Fazlası alınmadı.':
      'Herî zêde {sayi} wêne dikarin bên lêzêdekirin. Yên zêde nehatin '
          'girtin.',
  'Kamera açılamadı. Fotoğrafı galeriden ekleyebilirsiniz.':
      'Kamera venebû. Hûn dikarin wêneyê ji galeriyê lê zêde bikin.',
  'Fotoğraf eklenemedi.': 'Wêne nehat lêzêdekirin.',
  'Kamera': 'Kamera',
  'Galeri': 'Galerî',
  '{sira}. fotoğraf': 'Wêneya {sira}.',
  '{sira}. fotoğrafı kaldır': 'Wêneya {sira}. rake',
  'Video en fazla {sayi} MB olabilir. Daha kısa bir video seçin.':
      'Vîdyo herî zêde dikare {sayi} MB be. Vîdyoyeke kurttir hilbijêrin.',
  'Kamera açılamadı. Videoyu galeriden ekleyebilirsiniz.':
      'Kamera venebû. Hûn dikarin vîdyoyê ji galeriyê lê zêde bikin.',
  'Video eklenemedi.': 'Vîdyo nehat lêzêdekirin.',
  '1 MB’den küçük': 'Ji 1 MB biçûktir',
  'Video çek': 'Vîdyo bikişîne',
  'Video seç': 'Vîdyo hilbijêre',
  'Video eklendi': 'Vîdyo hat lêzêdekirin',
  'Videoyu kaldır': 'Vîdyoyê rake',

  // Beyaz Masa: talep detayı
  'Talep Detayı': 'Hûrguliyên Daxwazê',
  'Bu koda ait talep bulunamadı.': 'Bi vê kodê daxwaz nehat dîtin.',
  'Durum': 'Rewş',
  'Belediyenin Yanıtı': 'Bersiva Şaredariyê',
  'Talep Bilgileri': 'Agahiyên Daxwazê',
  'Takip kodu kopyalandı.': 'Koda şopandinê hat kopîkirin.',
  'Takip kodu': 'Koda şopandinê',
  'Talebinizi başka bir cihazdan bu kodla sorgulayabilirsiniz. Kodu '
          'başkalarıyla paylaşmayın.':
      'Hûn dikarin daxwaza xwe ji amûreke din bi vê kodê bipirsin. Kodê bi '
          'kesên din re parve nekin.',
  'Kodu kopyala': 'Kodê kopî bike',
  'Tamamlandı': 'Qediya',
  'Bekliyor': 'Li bendê ye',
  'Gönderilme': 'Dema şandinê',
  'Son güncelleme': 'Nûkirina dawî',
  'Öncesi': 'Berê',
  'Sonrası': 'Paşê',
  'Öncesi ve Sonrası': 'Berê û Paşê',
  'Gönderdiğiniz Fotoğraflar': 'Wêneyên We Şandine',
  'Sonuç Fotoğrafı': 'Wêneya Encamê',
  'Büyüt': 'Mezin bike',
  'Kapat': 'Bigire',
  'Fotoğraf yüklenemedi. Yeniden denemek için dokunun.':
      'Wêne nehat barkirin. Ji bo ceribandina dîsa lê bixin.',
  'Değerlendirme': 'Nirxandin',
  'Sonuçtan ne kadar memnun kaldınız?': 'Hûn çiqas ji encamê razî ne?',
  '{sayi} yıldız': '{sayi} stêrk',
  'İsteğe bağlıdır. Puan bir kez verilir, sonradan değiştirilemez.':
      'Ne mecbûrî ye. Puan carekê tê dayîn, paşê nayê guhertin.',
  'Puanı Gönder': 'Puanê Bişîne',
  'Değerlendirmeniz için teşekkür ederiz.': 'Ji bo nirxandina we spas dikin.',

  // Profil
  'Bildirim Tercihleri': 'Tercîhên Agahdariyê',
  'Beyaz Masa, haber, duyuru ve ihaleler': 'Maseya Spî, nûçe, daxuyanî û îhale',
  'Ulaşım Kartı': 'Karta Veguhastinê',
  'QR ve Ulaşım Kartım': 'QR û Karta Min a Veguhastinê',
  'Prototip, örnek veriyle çalışır': 'Prototîp e, bi daneyên mînak dixebite',
  'Görünüm': 'Dirûv',
  'Koyu Tema': 'Dirûvê Tarî',
  'Lacivert tonlarında koyu görünüm': 'Dirûvê tarî bi rengê şîna tarî',
  'Kürtçe çeviri sürüyor; çevrilmemiş bölümler Türkçe görünür.':
      'Wergera kurdî didome; beşên ku nehatine wergerandin bi tirkî xuya '
          'dibin.',
  'Hesabınız açılıyor...': 'Hesabê we vedibe...',
  'Lütfen bekleyin.': 'Ji kerema xwe li bendê bin.',
  'Hesabınıza ulaşılamadı': 'Negihîşt hesabê we',
  'Bağlantınızı kontrol edip yeniden deneyin.':
      'Girêdana xwe kontrol bikin û dîsa biceribînin.',
  'Yeniden dene': 'Dîsa biceribîne',
  'Çıkış yap': 'Derkeve',
  'Misafir Kullanıcı': 'Bikarhênerê Mêvan',
  'Uygulamanın bütün bölümlerini giriş yapmadan kullanabilirsiniz. Giriş '
          'yaparsanız Beyaz Masa talepleriniz hesabınızda saklanır.':
      'Hûn dikarin hemû beşên sepanê bêyî têketinê bi kar bînin. Heke hûn '
          'têkevin, daxwazên we yên Maseya Spî di hesabê we de tên parastin.',
  'Giriş Yap': 'Têkeve',
  'Kayıt Ol': 'Xwe Tomar Bike',
  'Adımı Düzenle': 'Navê Min Biguherîne',
  'Şifre Değiştir': 'Şîfreyê Biguherîne',
  'Çıkış Yap': 'Derkeve',
  'Çıkış yapıldı.': 'Hûn derketin.',
  'Hesabı Sil': 'Hesabê Jê Bibe',
  'Kaydet': 'Tomar bike',
  'Ad soyad': 'Nav û paşnav',
  'Vazgeç': 'Dev jê berde',

  // Mahallem
  'Mahallem': 'Taxa Min',
  'Mahallenizi seçin': 'Taxa xwe hilbijêrin',
  'Mahallenizi seçin; yol durumu, su kesintisi ve kış uyarılarını burada görün.':
      'Taxa xwe hilbijêrin; rewşa rê, qutbûna avê û hişyariyên zivistanê '
          'li vir bibînin.',
  'Mahalleyi değiştir': 'Taxê biguherîne',
  'Mahalle durumu yüklenemedi.': 'Rewşa taxê nehat barkirin.',
  'Yükleniyor…': 'Tê barkirin…',
  'Kar ve Yol Durumu': 'Rewşa Berf û Rê',
  'Kesinti ve Uyarılar': 'Qutbûn û Hişyarî',
  'Yol kapalı': 'Rê girtî ye',
  'Ekip çalışıyor': 'Ekîp dixebite',
  'Yol açık': 'Rê vekirî ye',
  'Güncel yol bilgisi girilmemiş.': 'Agahiya nû ya rê nehatiye nivîsandin.',
  'Girilmiş kesinti veya uyarı yok.':
      'Qutbûn an hişyariyeke tomarkirî tune ye.',
  'Su kesintisi': 'Qutbûna avê',
  'Kış uyarısı': 'Hişyariya zivistanê',
  'Bilgi': 'Agahî',
  'Başlangıç: {zaman}': 'Destpêk: {zaman}',
  'Bitiş: {zaman}': 'Dawî: {zaman}',
  'Tahmini bitiş: {zaman}': 'Dawiya texmînî: {zaman}',
  'Tahmini bitiş saati geçti; sürüyor olabilir.':
      'Dema dawiya texmînî derbas bû; dibe ku hîn berdewam bike.',
  'Son güncelleme: {zaman}': 'Nûkirina dawî: {zaman}',
};

const List<String> kurmanjiMonths = [
  'Çile',
  'Sibat',
  'Adar',
  'Nîsan',
  'Gulan',
  'Hezîran',
  'Tîrmeh',
  'Tebax',
  'Îlon',
  'Cotmeh',
  'Mijdar',
  'Kanûn',
];
