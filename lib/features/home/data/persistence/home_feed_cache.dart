import 'package:app_flutter/features/home/data/mappers/home_response_mapper.dart';
import 'package:app_flutter/features/home/data/persistence/home_feed_cache_entity.dart';
import 'package:app_flutter/features/home/domain/models/home_feed.dart';
import 'package:app_flutter/objectbox.g.dart';
import 'package:app_flutter/shared/data/persistence/account_scope.dart';
import 'package:app_flutter/shared/data/persistence/localized_snapshot_store.dart';

class HomeFeedCache
    extends LocalizedSnapshotStore<HomeFeedCacheEntity, HomeFeed> {
  HomeFeedCache(
    Store store, {
    required String environment,
    required Uri baseUrl,
  }) : this.lazy(() => store, environment: environment, baseUrl: baseUrl);

  HomeFeedCache.lazy(
    super.open, {
    required String environment,
    required Uri baseUrl,
  }) : super(
         scope: 'home:${accountScope(environment, baseUrl)}',
         scopeKey: HomeFeedCacheEntity_.scope,
         userKey: HomeFeedCacheEntity_.userId,
         languageKey: HomeFeedCacheEntity_.language,
         create: (scope, user, language, json) => HomeFeedCacheEntity(
           scope: scope,
           userId: user,
           language: language,
           rawJson: json,
         ),
         readJson: (row) => row.rawJson,
         readId: (row) => row.id,
         decode: HomeResponseMapper.parseFeed,
         encode: HomeResponseMapper.encodeFeed,
       );
}
