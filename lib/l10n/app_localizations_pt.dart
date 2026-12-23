// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get navHome => 'Início';

  @override
  String get navProfile => 'Perfil';

  @override
  String get routeNotFoundTitle => 'Página não encontrada';

  @override
  String get routeNotFoundMessage => 'Esta página não está disponível.';

  @override
  String get routeNotFoundGoHome => 'Ir para a página inicial';

  @override
  String homeGreeting(String name) {
    return 'Boas-vindas, $name!';
  }

  @override
  String get loginWelcomeBack => 'Bem-vindo de volta';

  @override
  String get loginEmailLabel => 'Seu e-mail';

  @override
  String get loginPasswordLabel => 'Sua senha';

  @override
  String get loginUnavailable =>
      'Entrar não está disponível. Esta compilação não tem um servidor configurado.';

  @override
  String get loginSignIn => 'Entrar';

  @override
  String get loginSigningIn => 'Entrando…';

  @override
  String get loginInvalidCredentials => 'E-mail ou senha inválidos.';

  @override
  String get loginInvalidRequest =>
      'Confira os campos de entrada e tente novamente.';

  @override
  String get loginPermissionDenied => 'Você não tem permissão para entrar.';

  @override
  String get loginRateLimited =>
      'Muitas tentativas. Tente novamente mais tarde.';

  @override
  String loginRetryAfter(int seconds) {
    final intl.NumberFormat secondsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Muitas tentativas. Tente novamente em $secondsString segundos.',
      one: 'Muitas tentativas. Tente novamente em 1 segundo.',
      zero: 'Muitas tentativas. Tente novamente agora.',
    );
    return '$_temp0';
  }

  @override
  String get loginServiceUnavailable =>
      'O serviço está temporariamente indisponível. Tente novamente mais tarde.';

  @override
  String get loginConnectionFailed =>
      'Não foi possível acessar o serviço. Confira sua conexão.';

  @override
  String get loginSecureStorageFailed =>
      'A sessão não pôde ser salva com segurança. Tente novamente mais tarde.';

  @override
  String get loginTimedOut => 'O serviço não respondeu a tempo.';

  @override
  String get loginCancelled => 'A entrada foi cancelada.';

  @override
  String get loginUnexpected => 'Falha ao entrar. Tente novamente mais tarde.';

  @override
  String get profileEditProfileData => 'Editar dados do perfil';

  @override
  String get profileSecuritySessions => 'Segurança e sessões';

  @override
  String get profileAppTheme => 'Tema do app';

  @override
  String get profileThemeLight => 'CLARO';

  @override
  String get profileThemeDark => 'ESCURO';

  @override
  String get profileThemeAuto => 'AUTO';

  @override
  String get profileOfflineMode => 'Modo offline';

  @override
  String get profileOfflineSubtitle => 'Salvar dados no dispositivo';

  @override
  String get profileSignOut => 'Sair';

  @override
  String get profileComingSoon => 'Em breve';

  @override
  String get profileAvatar => 'Foto do perfil';

  @override
  String get profileChangePhoto => 'Alterar foto';

  @override
  String get profileTakePhoto => 'Tirar foto';

  @override
  String get profileChooseFromGallery => 'Escolher da galeria';

  @override
  String get profileRemovePhoto => 'Remover foto';

  @override
  String get profileNameLabel => 'Nome';

  @override
  String get profileSavingName => 'Salvando…';

  @override
  String get profileNameInvalid => 'Informe um nome com 1 a 100 caracteres.';

  @override
  String get profileImageInvalid =>
      'Não foi possível processar esta imagem. Escolha outra foto.';

  @override
  String get profileImageTooLarge =>
      'A foto excede o limite de 2 MiB. Escolha uma imagem menor.';

  @override
  String get profileConflict =>
      'Seu perfil foi atualizado em outro lugar. Revise os dados mais recentes e tente novamente.';

  @override
  String get profileSessionExpired =>
      'Sua sessão expirou. Entre novamente para continuar.';

  @override
  String get profileSessionRenewedRetry =>
      'Sua sessão foi renovada. Tente novamente.';

  @override
  String get profileAccountMissing =>
      'Esta conta não foi encontrada no servidor.';

  @override
  String get profileStorageUnavailable =>
      'O armazenamento de fotos está indisponível. Você ainda pode editar seu nome.';

  @override
  String get profileServiceUnavailable =>
      'O serviço está temporariamente indisponível. Tente novamente mais tarde.';

  @override
  String get profileConnectionFailed =>
      'Não foi possível conectar ao serviço. Verifique sua conexão.';

  @override
  String get profileTimedOut => 'O serviço não respondeu a tempo.';

  @override
  String get profileCancelled => 'A ação foi cancelada.';

  @override
  String get profileUnexpected =>
      'A ação de perfil falhou. Tente novamente mais tarde.';

  @override
  String get profileLoading => 'Carregando perfil…';

  @override
  String get profileRetry => 'Tentar novamente';

  @override
  String get editProfileTitle => 'Editar perfil';

  @override
  String get editProfileUpdateTitle => 'Atualizar perfil';

  @override
  String get editProfileSaveChanges => 'Salvar alterações';

  @override
  String get editProfileSaved => 'Perfil atualizado.';

  @override
  String get securityTitle => 'Segurança';

  @override
  String get securityChangePassword => 'Alterar senha';

  @override
  String get securityCurrentPassword => 'Senha atual';

  @override
  String get securityNewPassword => 'Nova senha';

  @override
  String get securityUpdatePassword => 'Atualizar senha';

  @override
  String get securityBiometricAuthentication => 'Autenticação biométrica';

  @override
  String get securityBiometricUnlock => 'Desbloqueio biométrico';

  @override
  String get securityBiometricSubtitleIos =>
      'Exija Face ID ou Touch ID ao abrir o app';

  @override
  String get securityBiometricSubtitleAndroid =>
      'Exija impressão digital, rosto ou outra biometria ao abrir o app';

  @override
  String get securityBiometricUnsupported =>
      'Este dispositivo não oferece suporte a desbloqueio biométrico.';

  @override
  String get securityBiometricNotEnrolled =>
      'Cadastre uma biometria neste dispositivo para ativar o desbloqueio.';

  @override
  String get securityBiometricQueryFailed =>
      'Não foi possível verificar a disponibilidade biométrica. Tente novamente mais tarde.';

  @override
  String get securityBiometricToggleReason =>
      'Confirme sua identidade para alterar o desbloqueio biométrico.';

  @override
  String get securityBiometricUnlockReason =>
      'Confirme sua identidade para abrir o app.';

  @override
  String get securityBiometricCancelled =>
      'A confirmação biométrica foi cancelada.';

  @override
  String get securityBiometricFailed =>
      'A confirmação biométrica falhou. Tente novamente.';

  @override
  String get securityBiometricLockedOut =>
      'A biometria está temporariamente bloqueada. Tente novamente mais tarde.';

  @override
  String get securityBiometricPermanentlyLockedOut =>
      'A biometria está bloqueada. Desbloqueie o dispositivo nas configurações ou saia e entre com e-mail e senha.';

  @override
  String get securityBiometricReadFailed =>
      'Não foi possível verificar a configuração de desbloqueio biométrico neste dispositivo.';

  @override
  String get securityComingSoon => 'Em breve';

  @override
  String get securityBiometricNotAvailable =>
      'As biometrias não estão mais disponíveis neste dispositivo.';

  @override
  String get securityBiometricSaveFailed =>
      'O desbloqueio biométrico não pôde ser salvo neste dispositivo.';

  @override
  String get securityActiveSessions => 'Sessões ativas';

  @override
  String get securityActiveSessionsDescription =>
      'Gerencie os dispositivos conectados à sua conta.';

  @override
  String get securityLockTitle => 'App bloqueado';

  @override
  String get securityLockMessage =>
      'Confirme com a biometria para abrir o app.';

  @override
  String get securityLockRetry => 'Tentar novamente';

  @override
  String get securityLockSignOut => 'Sair';

  @override
  String get signOutRemoteUnconfirmed =>
      'Saída local concluída; a revogação no servidor não foi confirmada.';

  @override
  String get signOutProfileNotCleared =>
      'Não foi possível apagar o perfil salvo neste dispositivo.';

  @override
  String get signOutLocalBlocked =>
      'As credenciais salvas foram bloqueadas, mas não puderam ser apagadas.';

  @override
  String get signOutLocalFailed =>
      'Não foi possível remover ou bloquear as credenciais salvas neste dispositivo.';

  @override
  String get themeSaveFailed => 'O tema foi alterado, mas não pôde ser salvo.';

  @override
  String get notesTitle => 'Notas';

  @override
  String get notesRenewing => 'Renovando a sessão…';

  @override
  String get notesOpenFailed =>
      'Não foi possível abrir as notas. Reabra Notas para tentar novamente.';

  @override
  String get notesSaveFailed =>
      'Não foi possível salvar as alterações. Tente novamente.';

  @override
  String get notesLoadFailed =>
      'Não foi possível carregar as notas. Reabra Notas para tentar novamente.';

  @override
  String get notesEmpty => 'Nenhuma nota ainda';

  @override
  String notesNewTitle(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Nota $numberString';
  }

  @override
  String get notesAdd => 'Adicionar nota';

  @override
  String get notesDelete => 'Excluir nota';
}
