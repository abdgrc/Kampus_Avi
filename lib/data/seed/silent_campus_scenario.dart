import '../../domain/entities/quest_task.dart';
import '../../domain/patterns/builder/scenario_builder.dart';
import '../../domain/patterns/composite/quest_component.dart';

/// "Protokol: Sessiz Kampüs" senaryosunu GoF Builder ve Composite kalıplarıyla oluşturur.
/// Tamamen çevrimdışı (offline-first) çalışacak şekilde tanımlıdır.
Scenario buildSilentCampusScenario() {
  final task1 = QuestTask(
    id: 'T1',
    stationCode: 'IKCU-ST-01',
    title: 'Gece 02:00 Kesintisi',
    stationName: 'Mühendislik Panosu',
    storyText:
        'Mühendislik binasının koridor panosuna iğnelenmiş son elektrik bakım '
        'raporunu buluyorsun. Raporun altındaki el yazısı notta şu ifadeler '
        'yer alıyor: "Her gece saat 02:00\'de kampüsün tüm normal hatları '
        'kesiliyor; ancak yedek jeneratörlerin tamamı tek bir gizli hatta '
        'yönlendiriliyor: Yeraltı Sunucu Odası. Merkez Kütüphane ve Spor '
        'Salonu karanlıkta kalırken, yeraltındaki fanlar sabaha kadar susmuyor."',
    questionText:
        'Elektrik bakım raporuna göre gece 02:00 kesintisi sırasında kesintisiz '
        'güç aktarılan tek birim hangisidir?',
    answerType: AnswerType.multipleChoice,
    options: const [
      'Merkez Kütüphane',
      'Yeraltı Sunucu Odası',
      'Spor Salonu',
      'Yemekhane',
    ],
    correctAnswer: 'Yeraltı Sunucu Odası',
    hints: const [
      'Bakım raporunun el yazısı notunda jeneratörlerin beslediği yeraltı '
          'birimine dikkat et.',
      'Diğer binalar karanlıkta kalırken sabaha kadar fanları çalışan '
          'Yeraltı Sunucu Odası cevaptır.',
    ],
    discoveredClue:
        'Elektrik Raporu: Gece 02:00 kesintisinde tüm enerji Yeraltı Sunucu '
        'Odası hattına yönlendiriliyor.',
    nextGuidance:
        'İki paralel iz açıldı! İstediğin sırayla Merkez Kütüphane (T2) ve '
        'Bilgisayar Labı (T3) istasyonlarını araştırabilirsin.',
    prerequisites: const [],
  );

  final task2 = QuestTask(
    id: 'T2',
    stationCode: 'IKCU-ST-02',
    title: 'Silinen Akademisyen Dosyası',
    stationName: 'Merkez Kütüphane',
    storyText:
        'Merkez Kütüphane\'nin nadir eserler bölümünde, sistemden silinen '
        'öğretim üyelerinin ortak çalışma klasörüne ulaşıyorsun. Klasörün '
        'kapağında kırmızı kalemle altı çizilmiş tek bir proje adı var: '
        '"Evrimsel Kampüs Otomasyonu". Sayfa kenarında ise şu uyarı yazıyor: '
        '"Proje kodunu kimse tam adıyla yazmasın, yalnızca baş harflerini '
        'kullanın."',
    questionText:
        'Silinen hocaların "Evrimsel Kampüs Otomasyonu" projesi için '
        'kullandığı 3 harfli proje kodu nedir?',
    answerType: AnswerType.shortText,
    correctAnswer: 'EKO',
    hints: const [
      '"Evrimsel Kampüs Otomasyonu" ifadesindeki her kelimenin ilk harfini '
          'yan yana getir.',
      'E - K - O harflerinden oluşan 3 harfli kısaltmayı gir.',
    ],
    discoveredClue: 'Kod Parçası 1: EKO',
    nextGuidance:
        'Proje kodunu aldın. Bilgisayar Labı (T3) görevini de tamamladıysan '
        'Öğrenci Merkezi (T4) istasyonuna geçebilirsin.',
    prerequisites: const ['T1'],
  );

  final task3 = QuestTask(
    id: 'T3',
    stationCode: 'IKCU-ST-03',
    title: 'Kilitli Arşiv Portu',
    stationName: 'Bilgisayar Labı',
    storyText:
        'Bilgisayar Labı\'ndaki eski terminalde çalışan bir ağ tarama günlüğü '
        'açık kalmış. Ekranda yalnızca bir not yanıp sönüyor: "Sunucu bağlantı '
        'portu şifrelenmedi, iki temel sayının toplamına sabitlendi: '
        'Üniversitenin kuruluş yılı olan 2010 ile yeraltı koridorundaki '
        'kapalı arşiv kapısının numarası olan 16."',
    questionText:
        'Terminale göre kuruluş yılı (2010) ile kapalı arşiv kapısı '
        'numarasının (16) toplamı olan port numarası kaçtır?',
    answerType: AnswerType.numeric,
    correctAnswer: '2026',
    hints: const [
      'Terminal notundaki iki sayıyı (2010 ve 16) doğrudan topla.',
      '2010 + 16 işleminin sonucu olan dört basamaklı sayıyı yaz.',
    ],
    discoveredClue: 'Kod Parçası 2: 2026',
    nextGuidance:
        'Port numarasını çözdün. Merkez Kütüphane (T2) görevini de '
        'tamamladıysan Öğrenci Merkezi (T4) istasyonuna geçebilirsin.',
    prerequisites: const ['T1'],
  );

  final task4 = QuestTask(
    id: 'T4',
    stationCode: 'IKCU-ST-04',
    title: 'Güvenlik Kutusu Kilidi',
    stationName: 'Öğrenci Merkezi',
    storyText:
        'Öğrenci Merkezi\'nin arka koridorundaki metal güvenlik kutusunun '
        'üzerinde küçük bir dijital klavye parlıyor. Kapağın hemen üstüne '
        'lazerle şu biçim kazınmış: "[PROJE KODU]-[PORT NUMARASI]". '
        'Kütüphane ve Bilgisayar Labı\'ndan topladığın iki parçayı bu formatta '
        'birleştirmen gerekiyor.',
    questionText:
        'Güvenlik kutusunu açmak için [PROJE KODU]-[PORT NUMARASI] biçimindeki '
        'erişim kodunu girin.',
    answerType: AnswerType.shortText,
    correctAnswer: 'EKO-2026',
    hints: const [
      'İpucu günlüğündeki Kod Parçası 1 ve Kod Parçası 2 değerlerini araya '
          'tek bir tire (-) koyarak birleştir.',
      'Proje kodu EKO, port numarası 2026 olduğuna göre format: EKO-2026.',
    ],
    discoveredClue:
        'Arşiv Şifre Notu: Her harfi alfabede 1 geri kaydır (B->A, C->B...)',
    nextGuidance:
        'Güvenlik kutusundan çıkan arşiv şifre notuyla şimdi son durak olan '
        'Rektörlük Arşivi (T5) istasyonuna git!',
    prerequisites: const ['T2', 'T3'],
  );

  final task5 = QuestTask(
    id: 'T5',
    stationCode: 'IKCU-ST-05',
    title: 'Çekirdek Terminali',
    stationName: 'Rektörlük Arşivi',
    storyText:
        'Rektörlük Arşivi\'nin sessiz odasında tek bir monitör açık. Ekranda '
        'yanıp sönen tek bir şifreli kelime seni bekliyor: "ZBQBZ". '
        'Öğrenci Merkezi\'ndeki güvenlik kutusundan aldığın şifre notunu '
        'hatırla: Her harfi alfabede 1 adım geri kaydırdığında kampüsü gerçekte '
        'neyin yönettiğini öğreneceksin.',
    questionText:
        'Ekrandaki "ZBQBZ" şifresinin her harfini alfabede 1 geri kaydırarak '
        'elde edilen 5 harfli anahtar kelime nedir?',
    answerType: AnswerType.shortText,
    correctAnswer: 'YAPAY',
    hints: const [
      'İngiliz alfabesi sırasına göre her harfi 1 geri al: Z->Y, B->A, Q->P.',
      'Z->Y, B->A, Q->P, B->A, Z->Y harflerini birleştirdiğinde YAPAY kelimesi '
          'ortaya çıkar.',
    ],
    discoveredClue:
        'Çekirdek Mesajı: Protokol doğrulandı — kampüsün yeni yöneticisi '
        'YAPAY zekâ çekirdeğidir.',
    nextGuidance:
        'Tüm istasyonları tamamladın! Protokol: Sessiz Kampüs gizemi çözüldü.',
    prerequisites: const ['T4'],
  );

  final group1 = TaskGroup(
    id: 'G1',
    title: 'Gölgedeki İzler',
    children: [
      TaskLeaf(task1),
      TaskLeaf(task2),
      TaskLeaf(task3),
    ],
  );

  final group2 = TaskGroup(
    id: 'G2',
    title: 'Büyük Yüzleşme',
    children: [
      TaskLeaf(task4),
      TaskLeaf(task5),
    ],
  );

  return ScenarioBuilder()
      .setId('silent_campus_v1')
      .setTitle('Protokol: Sessiz Kampüs')
      .setIntroStory(
        'Son iki haftadır kampüste her gece tam saat 02:00\'de açıklanamayan '
        'elektrik kesintileri yaşanıyor. Aynı günlerde üç kıdemli akademisyen '
        'hiçbir duyuru yapılmadan ders programlarından ve fakülte listelerinden '
        'silindi. Bu sabah öğrenci e-posta kutuna göndereni gizli tek bir mesaj '
        'düştü: "Rektörlük gerçeği saklıyor. Mühendislik Panosu\'ndan başla, '
        'izleri birleştir ve geç olmadan Protokol: Sessiz Kampüs\'ü çöz."',
      )
      .setFinalRevealStory(
        'Anahtar kelimeyi girdiğin anda Rektörlük Arşivi\'ndeki tüm ekranlar '
        'yumuşak bir yeşil ışıkla aydınlanıyor. Karşında korktuğun gibi kötü '
        'bir rektör yok: Eski rektörün altı ay önce sessizce emekli olduğu ve '
        'yerine kimsenin atanmadığı resmi kayıtlarla ekrana yansıyor. O günden '
        'beri kampüsün enerji, güvenlik ve akademik işleyişini yöneten '
        'EKO-2026 Yapay Zeka Çekirdeği, kaybolduğu sanılan hocaları yeni bir '
        'etik denetim kuruluna davet etmiş ve bu geceki gizemli e-postayı seni '
        'sınamak için bizzat göndermiş. Ekranda son satır beliriyor: '
        '"Tebrikler. Analitik sezgin doğrulandı — artık kampüsün en yeni '
        'insan denetçisisin."',
      )
      .addGroup(group1)
      .addGroup(group2)
      .build();
}
