import 'package:app_flutter/features/menu/data/mappers/menu_response_mapper.dart';
import 'package:app_flutter/features/menu/data/persistence/menu_cache_entity.dart';
import 'package:app_flutter/features/menu/domain/models/menu_catalog.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:app_flutter/shared/data/persistence/account_scope.dart';
import 'package:app_flutter/shared/data/persistence/localized_snapshot_store.dart';

class MenuCache extends LocalizedSnapshotStore<MenuCacheEntity, MenuCatalog> {
  MenuCache(Store store, {required String environment, required Uri baseUrl})
    : this.lazy(() => store, environment: environment, baseUrl: baseUrl);

  MenuCache.lazy(
    super.open, {
    required String environment,
    required Uri baseUrl,
  }) : super(
         scope: 'menu:${accountScope(environment, baseUrl)}',
         scopeKey: MenuCacheEntity_.scope,
         userKey: MenuCacheEntity_.userId,
         languageKey: MenuCacheEntity_.language,
         create: (scope, user, language, json) => MenuCacheEntity(
           scope: scope,
           userId: user,
           language: language,
           rawJson: json,
         ),
         readJson: (row) => row.rawJson,
         readId: (row) => row.id,
         decode: MenuResponseMapper.parseCatalog,
         encode: MenuResponseMapper.encodeCatalog,
       );
}
