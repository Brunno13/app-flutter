// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;

import '../../features/auth/domain/repositories/auth_repository.dart' as _i787;
import '../../features/auth/presentation/viewmodels/auth_view_model.dart'
    as _i308;
import '../../features/note/domain/repositories/notes_repository.dart' as _i668;
import '../../features/note/presentation/viewmodels/notes_view_model.dart'
    as _i241;
import '../../features/profile/domain/repositories/profile_repository.dart'
    as _i894;
import '../../features/profile/domain/services/avatar_image_converter.dart'
    as _i402;
import '../../features/profile/domain/services/avatar_image_picker.dart'
    as _i563;
import '../../features/profile/domain/services/profile_display_name_sink.dart'
    as _i440;
import '../../features/profile/presentation/viewmodels/profile_view_model.dart'
    as _i972;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    gh.factory<_i241.NotesViewModel>(
      () => _i241.NotesViewModel(gh<_i668.NotesRepository>()),
    );
    gh.factory<_i972.ProfileViewModel>(
      () => _i972.ProfileViewModel(
        gh<_i894.ProfileRepository>(),
        gh<_i563.AvatarImagePicker>(),
        gh<_i402.AvatarImageConverter>(),
        gh<_i440.ProfileDisplayNameSink>(),
      ),
    );
    gh.factory<_i308.AuthViewModel>(
      () => _i308.AuthViewModel(gh<_i787.AuthRepository>()),
    );
    return this;
  }
}
