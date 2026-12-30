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
  String get navMenu => 'Menu';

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
    return 'Olá, $name';
  }

  @override
  String get homeSubtitle => 'Sua conta está pronta para uso.';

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
  String get profileAppThemeSubtitle => 'Escolha a aparência do aplicativo';

  @override
  String get profileThemeLight => 'Claro';

  @override
  String get profileThemeDark => 'Escuro';

  @override
  String get profileThemeAuto => 'Auto';

  @override
  String get profileOfflineMode => 'Modo offline';

  @override
  String get profileOfflineSubtitle => 'Salvar dados no dispositivo';

  @override
  String get profileSignOut => 'Sair';

  @override
  String get profileSignOutConfirmTitle => 'Sair da conta?';

  @override
  String get profileSignOutConfirmMessage =>
      'Você precisará entrar novamente com seu e-mail e senha para acessar sua conta.';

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
  String get profileSyncFailed =>
      'Não foi possível sincronizar o perfil neste dispositivo. Recarregue para conferir as alterações.';

  @override
  String get profileUnexpected =>
      'A ação de perfil falhou. Tente novamente mais tarde.';

  @override
  String get profileLoading => 'Carregando perfil…';

  @override
  String get profileRetry => 'Tentar novamente';

  @override
  String get editProfileTitle => 'Editar dados do perfil';

  @override
  String get editProfilePhotoSection => 'Foto de perfil';

  @override
  String get editProfilePhotoHint => 'Salva ao escolher · JPG ou PNG até 2 MB';

  @override
  String get editProfilePhotoUpdated => 'Foto atualizada com sucesso.';

  @override
  String get editProfilePhotoRemoved => 'Foto removida com sucesso.';

  @override
  String get editProfilePersonalDataSection => 'Dados pessoais';

  @override
  String get editProfileNameHelper =>
      'Este nome é exibido na tela inicial e no seu perfil.';

  @override
  String get profileErrorTitle => 'Não foi possível atualizar o perfil';

  @override
  String get editProfileUpdateTitle => 'Atualizar perfil';

  @override
  String get editProfileSaveChanges => 'Salvar nome';

  @override
  String get editProfileSaved => 'Nome atualizado com sucesso.';

  @override
  String get securityTitle => 'Segurança e sessões';

  @override
  String get securityCurrentPasswordHint => 'Digite sua senha atual';

  @override
  String get securityNewPasswordHint => 'Digite a nova senha';

  @override
  String get securityErrorTitle => 'Erro de segurança';

  @override
  String get securityBiometricErrorTitle => 'Autenticação biométrica';

  @override
  String get securityPasswordUpdatedSnackbar => 'Senha atualizada com sucesso.';

  @override
  String get securityRevokeSuccessSnackbar => 'Sessão revogada com sucesso.';

  @override
  String get securityRevokeOthersSuccessSnackbar =>
      'Outras sessões revogadas com sucesso.';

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
  String get securityShowPassword => 'Mostrar senha';

  @override
  String get securityHidePassword => 'Ocultar senha';

  @override
  String get securityPasswordPolicyHint =>
      'Use 15 ou mais caracteres (até 72 bytes UTF-8), diferente da senha atual.';

  @override
  String get securityPasswordEmpty => 'Informe a senha atual e a nova senha.';

  @override
  String get securityPasswordTooShort =>
      'A nova senha deve ter pelo menos 15 caracteres.';

  @override
  String get securityPasswordTooLong =>
      'A nova senha excede o limite de 72 bytes UTF-8.';

  @override
  String get securityPasswordSameAsCurrent =>
      'Escolha uma nova senha diferente da atual.';

  @override
  String get securityPasswordIncorrect => 'A senha atual está incorreta.';

  @override
  String get securityPasswordRateLimited =>
      'Muitas tentativas. Tente novamente mais tarde.';

  @override
  String securityPasswordRetryAfter(int seconds) {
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
  String get securityPasswordUpdating => 'Atualizando…';

  @override
  String get securityPasswordConfirmTitle => 'Atualizar senha?';

  @override
  String get securityPasswordConfirmMessage =>
      'Alterar sua senha desconectará todos os outros dispositivos ativos.';

  @override
  String get securityPasswordSuccessTitle => 'Senha atualizada';

  @override
  String get securityPasswordSuccessMessage =>
      'Sua senha foi alterada. Os outros dispositivos foram desconectados.';

  @override
  String get securitySessionsLoading => 'Carregando sessões ativas…';

  @override
  String get securityNoOtherSessions => 'Nenhuma sessão ativa encontrada';

  @override
  String get securityNoOtherActiveSessions => 'Nenhuma outra sessão ativa.';

  @override
  String get securityUnknownDevice => 'Dispositivo desconhecido';

  @override
  String get securityCurrentSession => 'Sessão atual';

  @override
  String securitySessionIpLabel(String ip) {
    return 'IP: $ip';
  }

  @override
  String get securityRevokeSession => 'Revogar sessão';

  @override
  String get securityRevokeOtherSessions => 'Revogar todas as outras sessões';

  @override
  String get securityRevokeConfirmTitle => 'Revogar sessão?';

  @override
  String get securityRevokeConfirmMessage =>
      'Este dispositivo precisará entrar novamente.';

  @override
  String get securityRevokeCurrentConfirmMessage =>
      'Você será desconectado deste dispositivo imediatamente.';

  @override
  String get securityRevokeOthersConfirmTitle => 'Revogar outras sessões?';

  @override
  String get securityRevokeOthersConfirmMessage =>
      'Todos os outros dispositivos serão desconectados e precisarão entrar novamente.';

  @override
  String get securityRevokeSuccessTitle => 'Sessão revogada';

  @override
  String get securityRevokeSuccessMessage =>
      'A sessão do dispositivo selecionado foi revogada.';

  @override
  String get securityRevokeOthersSuccessTitle => 'Sessões revogadas';

  @override
  String get securityRevokeOthersSuccessMessage =>
      'Todas as outras sessões de dispositivos foram revogadas.';

  @override
  String get securitySessionRenewedRetry =>
      'Sua sessão foi renovada. Tente novamente.';

  @override
  String get securitySessionRevoked =>
      'Sua sessão não está mais ativa. Entre novamente.';

  @override
  String get securityInvalidRequest =>
      'Confira os dados informados e tente novamente.';

  @override
  String get securityConnectionFailed =>
      'Não foi possível conectar ao serviço. Verifique sua conexão.';

  @override
  String get securityTimedOut => 'O serviço não respondeu a tempo.';

  @override
  String get securityCancelled => 'A ação foi cancelada.';

  @override
  String get securityServiceUnavailable =>
      'O serviço está temporariamente indisponível. Tente novamente mais tarde.';

  @override
  String get securityUnexpected =>
      'A ação de segurança falhou. Tente novamente mais tarde.';

  @override
  String get securityRetry => 'Tentar novamente';

  @override
  String get dialogOk => 'OK';

  @override
  String get dialogConfirm => 'Confirmar';

  @override
  String get dialogCancel => 'Cancelar';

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

  @override
  String get loginForgotPassword => 'Esqueceu a senha?';

  @override
  String get loginSubtitle => 'Entre na sua conta para continuar.';

  @override
  String get loginErrorTitle => 'Não foi possível entrar';

  @override
  String get loginInvalidCredentialsTitle => 'Credenciais inválidas';

  @override
  String get loginUnavailableTitle => 'Entrada indisponível';

  @override
  String get serviceUnavailableTitle => 'Serviço indisponível';

  @override
  String get serviceUnavailableMessage =>
      'O serviço não está respondendo no momento. Verifique sua conexão e tente novamente.';

  @override
  String get actionTryAgain => 'Tentar novamente';

  @override
  String get loginNoAccountPrompt => 'Não tem uma conta?';

  @override
  String get loginSignUpLink => 'Criar conta';

  @override
  String get signUpTitle => 'Criar conta';

  @override
  String get signUpSubtitle => 'Informe seus dados para começar.';

  @override
  String get signUpNameLabel => 'Nome completo';

  @override
  String get signUpEmailLabel => 'E-mail';

  @override
  String get signUpPasswordLabel => 'Senha';

  @override
  String get signUpPasswordHelper => 'Use pelo menos 15 caracteres.';

  @override
  String get signUpConfirmPasswordLabel => 'Confirmar senha';

  @override
  String get signUpSubmit => 'Criar conta';

  @override
  String get signUpHaveAccountPrompt => 'Já tem uma conta?';

  @override
  String get signUpSignInLink => 'Entrar';

  @override
  String get signUpNameError => 'Informe pelo menos 2 caracteres.';

  @override
  String get signUpEmailError => 'Informe um endereço de e-mail válido.';

  @override
  String get signUpPasswordError =>
      'A senha deve ter pelo menos 15 caracteres.';

  @override
  String get signUpPasswordTooLongError =>
      'A senha excede o limite de 72 bytes UTF-8.';

  @override
  String get actionClear => 'Limpar';

  @override
  String get actionClose => 'Fechar';

  @override
  String get signUpConfirmPasswordError => 'As senhas não coincidem.';

  @override
  String get resetPasswordTitle => 'Redefinir senha';

  @override
  String get resetPasswordSubtitle =>
      'Informe o e-mail associado à sua conta para enviarmos um link de recuperação.';

  @override
  String get resetPasswordSendLink => 'Enviar link';

  @override
  String get resetPasswordBackToLogin => 'Voltar para entrar';

  @override
  String get homeOpenProfile => 'Abrir Perfil';

  @override
  String get homeSummarySection => 'Resumo';

  @override
  String get homeLoading => 'Carregando início';

  @override
  String get homeLoadErrorTitle => 'Não foi possível carregar';

  @override
  String get homeLoadErrorDescription =>
      'Verifique sua conexão com a internet e tente novamente.';

  @override
  String get homeEmptyTitle => 'Nenhum resumo ativo ainda';

  @override
  String get homeEmptyDescription =>
      'Conforme você utilizar as funcionalidades no Menu, os resumos aparecerão aqui.';

  @override
  String get homeExploreMenu => 'Explorar Menu';

  @override
  String get homeWidgetErrorMessage =>
      'Não foi possível atualizar este resumo.';

  @override
  String get homeWidgetRetry => 'Tentar';

  @override
  String get homeWidgetNoData => 'Nenhum resumo disponível ainda.';

  @override
  String get homeWidgetSummaryFallback =>
      'Nenhuma prévia disponível para este resumo.';

  @override
  String get menuTitle => 'Menu';

  @override
  String get menuSubtitle => 'Acesse todas as funcionalidades disponíveis';

  @override
  String get menuSearchPlaceholder => 'Buscar funcionalidade...';

  @override
  String get menuLoading => 'Carregando funcionalidades';

  @override
  String get menuLoadErrorTitle => 'Não foi possível carregar o menu';

  @override
  String get menuLoadErrorDescription =>
      'Verifique sua conexão com a internet e tente novamente.';

  @override
  String get menuEmptyTitle => 'Nenhuma funcionalidade disponível';

  @override
  String get menuEmptyDescription =>
      'Não há funcionalidades habilitadas para sua conta no momento.';

  @override
  String get menuSearchEmptyTitle => 'Nenhuma funcionalidade encontrada';

  @override
  String menuSearchEmptyDescription(String query) {
    return 'Não encontramos resultados para \"$query\". Tente outro termo.';
  }

  @override
  String get menuClearSearch => 'Limpar busca';

  @override
  String get menuUpdateBadge => 'Atualizar';

  @override
  String get featureUpdateRequiredTitle => 'Atualização necessária';

  @override
  String get featureUpdateRequiredMessage =>
      'Esta funcionalidade requer uma versão mais recente do aplicativo. Atualize para continuar.';

  @override
  String get featureUpdateNotNow => 'Agora não';

  @override
  String get featureUpdateAction => 'Atualizar';

  @override
  String get featureAccessDeniedTitle => 'Acesso não permitido';

  @override
  String get featureAccessDeniedMessage =>
      'Você não tem mais permissão para acessar esta funcionalidade.';

  @override
  String get featureDisabledTitle => 'Funcionalidade indisponível';

  @override
  String get featureDisabledMessage =>
      'Esta funcionalidade não está disponível no momento.';

  @override
  String get featureModuleUnavailable =>
      'Esta funcionalidade ainda não está disponível no app.';

  @override
  String get featureDialogAcknowledge => 'Entendi';

  @override
  String get featureRateLimited =>
      'Muitas solicitações. Aguarde um instante e tente novamente.';

  @override
  String featureRateLimitedSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Muitas solicitações. Tente novamente em $seconds segundos.',
      one: 'Muitas solicitações. Tente novamente em 1 segundo.',
    );
    return '$_temp0';
  }

  @override
  String get profileSync => 'Sincronização';

  @override
  String profileSyncPendingCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pendentes',
      one: '1 pendente',
    );
    return '$_temp0';
  }

  @override
  String get profileSignOutPendingMessage =>
      'Existem alterações salvas apenas neste dispositivo que ainda não foram sincronizadas. Se você sair agora, esses dados poderão ser perdidos.';

  @override
  String get syncTitle => 'Sincronização';

  @override
  String get syncSectionTitle => 'Itens de sincronização';

  @override
  String get syncSectionSubtitleOnline =>
      'Toque em um item para sincronizar manualmente.';

  @override
  String get syncSectionSubtitleOffline =>
      'Aguardando reconexão para sincronizar.';

  @override
  String get syncOfflineTitle => 'Sem conexão com o servidor';

  @override
  String get syncOfflineMessage =>
      'Suas alterações continuam salvas neste dispositivo e serão sincronizadas quando a conexão voltar.';

  @override
  String get syncAppConfigTitle => 'Configurações do app';

  @override
  String get syncAppConfigScope => 'Menu, perfil e preferências';

  @override
  String get syncBadgeFeatured => 'Principal';

  @override
  String get syncBadgePending => 'Pendente';

  @override
  String get syncBadgeError => 'Falha ao sincronizar';

  @override
  String get syncStatusSyncing => 'Sincronizando...';

  @override
  String get syncErrorRetryHint => 'Toque para tentar novamente.';

  @override
  String syncLastSyncedAt(String date, String time) {
    return 'Sincronizado: $date · $time';
  }

  @override
  String get syncNeverSynced => 'Ainda não sincronizado';

  @override
  String get syncActionAll => 'Sincronizar tudo';

  @override
  String get syncAppConfigSuccessSnackbar =>
      'Configurações do app sincronizadas.';

  @override
  String get syncAppConfigErrorSnackbar =>
      'Falha ao sincronizar configurações do app.';

  @override
  String syncItemSuccessSnackbar(String name) {
    return '$name: sincronização concluída.';
  }

  @override
  String syncItemErrorSnackbar(String name) {
    return 'Falha ao sincronizar $name.';
  }

  @override
  String get syncAllSuccessSnackbar => 'Todos os itens foram sincronizados.';

  @override
  String get syncAllPartialErrorSnackbar =>
      'Alguns itens não puderam ser sincronizados.';
}
