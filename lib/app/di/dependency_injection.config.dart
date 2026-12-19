// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;

import '../../features/auth/domain/repositories/auth_repository.dart' as _i787;
import '../../features/auth/presentation/viewmodels/auth_view_model.dart'
    as _i308;
import '../../features/note/data/objectbox/objectbox_notes_repository.dart'
    as _i219;
import '../../features/note/domain/repositories/notes_repository.dart' as _i668;
import '../../features/note/presentation/viewmodels/notes_view_model.dart'
    as _i241;
import '../../objectbox.g.dart' as _i424;
import '../../shared/data/security/flutter_secure_storage_adapter.dart'
    as _i228;
import '../../shared/domain/security/secure_storage.dart' as _i162;
import '../theme/theme_view_model.dart' as _i22;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    gh.lazySingleton<_i22.ThemeViewModel>(() => _i22.ThemeViewModel());
    gh.lazySingleton<_i162.SecureStorage>(
      () => _i228.FlutterSecureStorageAdapter(gh<_i558.FlutterSecureStorage>()),
    );
    gh.factory<_i308.AuthViewModel>(
      () => _i308.AuthViewModel(gh<_i787.AuthRepository>()),
    );
    gh.lazySingleton<_i668.NotesRepository>(
      () => _i219.ObjectBoxNotesRepository(gh<_i424.Store>()),
    );
    gh.factory<_i241.NotesViewModel>(
      () => _i241.NotesViewModel(gh<_i668.NotesRepository>()),
    );
    return this;
  }
}
