// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Basque (`eu`).
class AppLocalizationsEu extends AppLocalizations {
  AppLocalizationsEu([String locale = 'eu']) : super(locale);

  @override
  String get appTitle => 'Eco\'clock Network';

  @override
  String get tabHome => 'Hasi';

  @override
  String get tabTask => 'Ataza';

  @override
  String get tabCredits => 'Kredituak';

  @override
  String get tabNode => 'Nodoa';

  @override
  String get tabDonate => 'Eman dohaintza';

  @override
  String get tabSettings => 'Ezarpenak';

  @override
  String welcome(String name) {
    return 'Ongi etorri, $name';
  }

  @override
  String userId(String id) {
    return 'Erabiltzaile-identifikatzailea: $id';
  }

  @override
  String get refreshAll => 'Freskatu dena';

  @override
  String get requestTask => 'Eskatu etxeko lanak';

  @override
  String get logout => 'Saioa itxi';

  @override
  String get taskSent => 'Zeregina behar bezala bidali da';

  @override
  String errorGeneric(String error) {
    return 'Akatsa: $error';
  }

  @override
  String get settingsTitle => 'Ezarpenak';

  @override
  String get language => 'Hizkuntza';

  @override
  String version(String version) {
    return 'Bertsioa $version';
  }

  @override
  String get update => 'Eguneratu';

  @override
  String get updateDescription =>
      'Egiaztatu bertsio berri bat eskuragarri dagoen';

  @override
  String get quickActions => 'Ekintza azkarrak';

  @override
  String get nodeMember => 'Nodo-kidea';

  @override
  String get expeditionFallback => 'Espedizioa';

  @override
  String tasksProgress(int current, int goal, String percent) {
    return '$current / $goal zereginak · $percent%';
  }

  @override
  String get userFallback => 'erabiltzailea';

  @override
  String newTask(String type) {
    return 'Zeregin berria: $type';
  }

  @override
  String taskId(String id) {
    return 'ID: $id';
  }

  @override
  String get manualTasks => 'Eskuzko';

  @override
  String get autoTasks => 'Automatikoa';

  @override
  String get taskPayload => 'Ataza-datuak (karga):';

  @override
  String get computeAndSubmit => 'Kalkulatu eta bidali';

  @override
  String get noTasksAvailable =>
      'Une honetan ez dago zereginik eskuragarri. Mesedez, saiatu berriro geroago.';

  @override
  String get retry => 'Saiatu berriro';

  @override
  String get taskSentSuccess => 'Zeregina behar bezala bidali da';

  @override
  String get totalCredits => 'Kreditu-kopuru osoa';

  @override
  String get recentHistory => 'Azkenaldiko historia';

  @override
  String get noRecentActivity => 'Azkenaldiko jarduerarik ez';

  @override
  String creditEntry(String amount, String taskId) {
    return '$amount kredituak · zeregina #$taskId';
  }

  @override
  String get streak => 'Segida';

  @override
  String get week => 'Astea';

  @override
  String get totalTasks => 'Zeregin guztiak';

  @override
  String get updateHistory => 'Eguneratu';

  @override
  String get loginTitle => 'Saioa hasi';

  @override
  String get registerTitle => 'Sortu kontua';

  @override
  String get loginSubtitle => 'Sartu zure informatika-dohaintzen kontuan';

  @override
  String get registerSubtitle => 'Bat egin ingurumen-jarraipeneko sarearekin';

  @override
  String get username => 'Erabiltzailea';

  @override
  String get email => 'Posta elektronikoa';

  @override
  String get password => 'Pasahitza';

  @override
  String get keepSession => 'Mantendu saioa irekita';

  @override
  String get loginButton => 'Sartu';

  @override
  String get registerButton => 'Erregistratu';

  @override
  String get forgotPassword => 'Pasahitza ahaztu duzu?';

  @override
  String get noAccount => 'Ez duzu konturik? Eman izena';

  @override
  String get hasAccount => 'Baduzu konturik? Hasi saioa';

  @override
  String get checkingSession => 'Saioa egiaztatzen...';

  @override
  String get donateTitle => 'Babestu Eco\'clock Network';

  @override
  String get donateDescription =>
      'Zure dohaintzaren % 95 zuzenean bazkide diren GKEetara bideratzen da. Gainerako % 5a plataforma mantentzeko eta garatzeko erabiltzen da.';

  @override
  String get chooseAmount => 'Aukeratu zenbateko bat';

  @override
  String get otherAmount => 'Beste kopuru bat';

  @override
  String get donateNow => 'Egin dohaintza orain';

  @override
  String get donateRedirectInfo =>
      'Stripe-ra bideratuko zaitugu, ordainketa modu seguruan burutzeko. Banku-kontua prest dagoenean, esteka hau eguneratu egingo da.';

  @override
  String get paymentLinkError => 'Ezin izan da ordainketa-esteka ireki';

  @override
  String get levelExplorer => 'Esploratzailea';

  @override
  String get levelSensor => 'Sentsorea';

  @override
  String get levelSentinel => 'Zaintzailea';

  @override
  String get levelLighthouse => 'Itsasargia';

  @override
  String nextLevel(String level) {
    return 'Jarraitzen: $level';
  }

  @override
  String streakDays(int days) {
    return 'Segida $days d';
  }

  @override
  String get achievementFirstContribution => 'Lehen ekarpena';

  @override
  String get achievementWeekActive => 'Aste aktiboa';

  @override
  String get achievementTwoHabitats => 'Bi habitat';

  @override
  String get achievementFirstNode => 'Lehen nodoa';

  @override
  String get achievementHundredTasks => '100 zeregin';

  @override
  String get nodeCreate => 'Sortu nodoa';

  @override
  String get nodeJoinByCode => 'Sartu kodearekin';

  @override
  String get nodeName => 'Nodo-izena';

  @override
  String get nodeCode => 'Gonbidapen-kodea';

  @override
  String get nodeLeave => 'Irten nodotik';

  @override
  String get nodeDelete => 'Ezabatu nodoa';

  @override
  String get nodeRename => 'Aldatu nodoaren izena';

  @override
  String get nodeMembers => 'Kideak';

  @override
  String get nodeRequests => 'Aplikazioak';

  @override
  String get nodePublic => 'Nodo publikoak';

  @override
  String get nodeJoinRequest => 'Sartzeko eskaera';

  @override
  String get nodeCreated => 'Nodoa arrakastaz sortu da';

  @override
  String get nodeJoined => 'Nodoarekin bat egin duzu';

  @override
  String get nodeLeft => 'Nodoa utzi duzu';

  @override
  String get nodeDeleted => 'Nodoa ezabatua';

  @override
  String get nodeNameUpdated => 'Eguneratutako izena';

  @override
  String get cancel => 'Utzi';

  @override
  String get confirm => 'Berretsi';

  @override
  String get save => 'Gorde';

  @override
  String get delete => 'Ezabatu';

  @override
  String get leave => 'Irten';

  @override
  String get roleAdmin => 'Administratzailea';

  @override
  String get roleMember => 'Kide';

  @override
  String get logoFrame => 'Logotipo-markoa';

  @override
  String get noPendingRequests => 'Ez dago eskaera pendenterik.';

  @override
  String get changeLogo => 'Aldatu logotipoa';

  @override
  String get transferLeadership => 'Lidergoa eskualdatu';

  @override
  String get kickMember => 'Kanporatu';

  @override
  String get achievementsTitle => 'Lorpenak';

  @override
  String get maxLevel => 'Gehienezko maila';

  @override
  String get noneFrame => 'Bat ere ez';

  @override
  String get uploading => 'Igotzen...';

  @override
  String get wantsToJoin => 'Bat egin nahi du';

  @override
  String get inviteLink => 'Lotura-elementua';

  @override
  String get completeExpeditionsForFrames =>
      'Osatu espedizioak markoak desblokeatzeko.';

  @override
  String get expeditionArcticName => 'Izotz-nabigatzaileak';

  @override
  String get expeditionArcticDescription =>
      'Neguko espedizioa: Artikoko izotz-urtzea monitorizatzea. Osatu zereginak eta kanpoko jarduera —kuadrantea erabiliz— lorpena eskuratzeko eta Artikoko fitxako hexagonoak koloreztatzeko.';

  @override
  String get expeditionAutumnName => 'Udazkeneko espedizioa';

  @override
  String get expeditionAutumnDescription =>
      'Udazkeneko espedizioa: biodibertsitatearen jarraipena (onddoak). Osatu sareko zereginak, helburu kolektiborantz aurrera egiteko.';

  @override
  String get navigatorBannerReady =>
      'Zure nabigatzailearen gutun-azala prest dago';

  @override
  String get navigatorBannerSent =>
      'Gutun-azala bidali da — osatu kanpoko jarduera';

  @override
  String get navigatorBannerValidated =>
      'Kanpoko jarduera balioztatu da — Izotz Nabigatzailea!';

  @override
  String get navigatorSendButton => 'Gutun-azala bidali';

  @override
  String get navigatorResendButton => 'Berriro bidali';

  @override
  String get navigatorSending => 'Bidaltzen…';

  @override
  String get navigatorSentSuccess =>
      'Gutun-azala bidali da! Begiratu zure posta.';

  @override
  String navigatorSendError(String error) {
    return 'Errorea gutun-azala bidaltzean: $error';
  }

  @override
  String navigatorHexTasksCounter(
      int hexCount, int hexThreshold, int taskCount, int taskThreshold) {
    return '$hexCount/$hexThreshold hex · $taskCount/$taskThreshold ataza';
  }

  @override
  String get impactMapTitle => 'Inpaktu mapa';

  @override
  String get impactTileArctic => 'Artikoa';

  @override
  String get impactTileMediterranean => 'Mediterraneoa';

  @override
  String get impactTabOnlyMe => 'Ni bakarrik';

  @override
  String get impactTabMyNode => 'Nire nodoa';

  @override
  String get impactTabNetwork => 'Sarea';

  @override
  String get impactTabOnlyMeDesc => 'Zure inpaktu pertsonala';

  @override
  String get impactTabMyNodeDesc => 'Zure nodoaren inpaktua';

  @override
  String get impactTabNetworkDesc => 'Sare osoaren inpaktua';

  @override
  String impactHexesUnlocked(int count) {
    return '$count hexagono desblokeatuta';
  }

  @override
  String impactTotalHexes(int total) {
    return 'Guztira: $total hexagono';
  }

  @override
  String get impactNoHexes => 'Oraindik ez duzu hexagonorik desblokeatu';

  @override
  String get impactGoldenHex => 'Hexagono urrea';

  @override
  String get impactNavigatorTitle => 'Izotz Nabigatzaileak';

  @override
  String get impactScopeNodeSoon => 'Nodoaren ikuspegia: laster';

  @override
  String get impactScopeNetworkSoon => 'Sarearen ikuspegia: laster';

  @override
  String get impactCenterMap => 'Zentratu';

  @override
  String get impactArcticHint => 'Artikoa · arrastatu / zoom';

  @override
  String get impactNoHexesHint =>
      'Oraindik ez duzu hexagonorik desblokeatu. Osatu atazak inpaktu-guneetan mapa koloreztatzeko.';

  @override
  String get settingsTheme => 'Gaia';

  @override
  String get themeLight => 'Eguna';

  @override
  String get themeDark => 'Gaua';

  @override
  String get themeDusk => 'Ilunabarra';

  @override
  String impactParticipants(int count) {
    return 'Parte-hartzaileak: $count';
  }

  @override
  String get impactNoNode =>
      'Oraindik ez zara inongo nodotakoa. Batu nodo batera bere mapa ikusteko.';

  @override
  String get impactScopeError => 'Ezin izan da mapa kargatu. Saiatu berriro.';

  @override
  String get impactRetry => 'Saiatu berriro';

  @override
  String get autoModeTitle => 'Modu automatikoa';

  @override
  String get autoModeSubtitle =>
      'Zereginak banan-banan kalkulatzen ditu aplikazioa irekita dagoen bitartean eta pantaila piztuta mantentzen du.';

  @override
  String get autoModeOnlyCharging => 'Kargatzen ari denean soilik';

  @override
  String get autoModeOnlyWifi => 'Wi-Fi bidez soilik';

  @override
  String autoModeStatusRunning(int count) {
    return 'Martxan · $count zeregin saio honetan';
  }

  @override
  String get autoModeStatusWaiting => 'Kargagailuaren edo Wi-Fi-aren zain…';

  @override
  String get autoModeStatusStopped =>
      'Errore segidaren ondoren gelditu da. Egiaztatu konexioa eta saiatu berriro.';
}
