# Nexora Tutor app: folders (Clean Architecture)

Every feature follows the same folders. Do not change this.

```
lib/features/<feature>/
  data/
    models/         data classes + JSON (no separate entities)
    datasources/    the server (ApiClient) and the phone (LocalCache, preferences)
    repositories/   implements the domain repository with the datasources
  domain/
    repositories/   abstract repository (what the feature can do)
    usecases/       one class per action, with the rules
  presentation/
    bloc/           cubits (state)
    pages/          screens
    widgets/        parts of screens
```

Rules (checked by `test/architecture_test.dart`, run with `flutter test`):

1. No other folders inside a feature.
2. A page or widget file is at most **300 lines**. Split big screens into `presentation/widgets`.
3. Pages, widgets and cubits use **usecases** only: never `ApiClient`, `LocalCache`,
   preferences, datasources or repositories.
4. `domain` never imports the network, the phone storage, datasources or Flutter widgets.

Flow of a call:

```
page / cubit -> usecase -> repository (abstract) -> repository impl -> datasource -> server / phone
```

Shared code is in `lib/core` (network, storage, theme, common widgets, `di/injection.dart`).
