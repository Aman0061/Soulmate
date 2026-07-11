# PIN-код для входа в приложение

## Проблема

Приложение хранит личные моменты пары (фото, локации, переписку через комментарии). Сейчас единственная защита — сессия Supabase: если телефон разблокирован, любой может открыть приложение и увидеть всё. Нужен дополнительный локальный PIN-код (4 цифры), опциональный, включаемый в настройках.

## Область действия

- PIN спрашивается **только при полном холодном старте приложения** (после force-quit), не при возврате из фона/переключении между приложениями.
- PIN **привязан к устройству**, не к аккаунту Supabase — у каждого партнёра свой PIN на своём телефоне. Ничего не пишется в БД.
- PIN **опционален** — выключен по умолчанию, включается тумблером в Настройках.
- Забыли PIN → выход из аккаунта и повторный логин (без отдельного flow восстановления).

## Хранение

- Пакет `flutter_secure_storage` (Keychain на iOS, EncryptedSharedPreferences/Keystore на Android).
- Хранится **SHA-256 хеш** PIN-кода (пакет `crypto`, уже транзитивная зависимость через `supabase_flutter` — добавляется как прямая), не сам PIN в открытом виде.
- Отдельного флага "PIN включён" нет — источник истины: наличие хеша в secure storage. Упрощает состояние, нечему рассинхронизироваться.
- Без лимита попыток / временной блокировки при неверном вводе (YAGNI для 4-значного локального PIN уровня "не даём случайному человеку с разблокированным телефоном").

## Компоненты

### `lib/core/providers/pin_provider.dart`
`PinNotifier extends StateNotifier<bool>` — состояние: включён ли PIN. Паттерн идентичен `ThemeNotifier` (`theme_provider.dart`): синхронный дефолт `false` в конструкторе, асинхронная подгрузка сразу после.

```dart
class PinNotifier extends StateNotifier<bool> {
  PinNotifier() : super(false) {
    _load();
  }

  static const _storage = FlutterSecureStorage();
  static const _hashKey = 'pin_hash';

  Future<void> _load() async {
    final hash = await _storage.read(key: _hashKey);
    state = hash != null;
  }

  Future<void> setPin(String pin) async {
    await _storage.write(key: _hashKey, value: _hashPin(pin));
    state = true;
  }

  Future<bool> verify(String pin) async {
    final hash = await _storage.read(key: _hashKey);
    return hash != null && hash == _hashPin(pin);
  }

  Future<void> clearPin() async {
    await _storage.delete(key: _hashKey);
    state = false;
  }

  String _hashPin(String pin) => sha256.convert(utf8.encode(pin)).toString();
}

final pinProvider = StateNotifierProvider<PinNotifier, bool>((ref) => PinNotifier());
```

### `lib/features/auth/widgets/pin_pad.dart`
Переиспользуемый виджет: 4 точки-индикатора прогресса ввода + сетка цифр 1-9, 0, backspace. Параметры: `onCompleted(String pin)` (вызывается по вводу 4-й цифры), опциональный `errorText`/тряска для невалидного PIN, опциональный `title`/`subtitle`. Используется на всех трёх экранах ниже — избегаем дублирования вёрстки клавиатуры.

### `lib/features/auth/screens/pin_lock_screen.dart`
Полноэкранная блокировка. Использует `PinPad` в режиме проверки:
- Верный PIN → `pushReplacement` на `AppShell`.
- Неверный → тряска, сброс ввода, без ограничения попыток.
- Внизу текстовая кнопка «Забыли PIN? Выйти из аккаунта» → `authProvider.notifier.logout()` **и** `pinProvider.notifier.clearPin()` (иначе после повторного логина PIN снова спросится, а ввести уже нечего), затем `pushAndRemoveUntil` на `AuthScreen` (тот же паттерн, что уже используется в `profile_screen.dart` для обычного логаута).

### `lib/features/auth/screens/pin_setup_screen.dart`
Два шага в одном экране (внутренний `setState` для переключения):
1. «Придумайте PIN-код» — ввод 4 цифр, сохраняется временно в памяти.
2. «Повторите PIN-код» — второй ввод. Совпало → `pinProvider.notifier.setPin(pin)`, `Navigator.pop(context)` с результатом `true`. Не совпало → ошибка на шаге 2, шаг 1 не сбрасывается, PIN нужно ввести заново на шаге 2.

Также используется в обратном направлении — для отключения PIN (см. ниже), в режиме «подтвердите текущий PIN» вместо двухшаговой установки.

### Изменения в `lib/features/profile/screens/settings_screen.dart`
В секции «АККАУНТ» — новый `_buildSwitchTile`-элемент «PIN-код» / «Защита входа в приложение», `value: ref.watch(pinProvider)`.
- `true → false` (пользователь выключает): сначала экран подтверждения текущего PIN (тот же `PinPad`, режим verify через `pinProvider.notifier.verify`), только после успеха — `clearPin()`. Не даёт выключить защиту случайным свайпом тоггла без знания PIN.
- `false → true`: пуш `PinSetupScreen`, тумблер визуально включается только если экран вернул успех.

### Изменения в `lib/features/auth/screens/splash_screen.dart`
После существующей проверки `authState.user == null` (ветка "не залогинен" не меняется — PIN не нужен, пока нет сессии):
```dart
if (authState.user == null) {
  // как сейчас → OnboardingScreen
} else if (ref.read(pinProvider)) {
  // → PinLockScreen (сам уходит на AppShell после верного PIN)
} else {
  // как сейчас → AppShell
}
```

## Зависимости (pubspec.yaml)

- `flutter_secure_storage: ^9.2.2` — новая прямая зависимость.
- `crypto` — уже транзитивная (через `supabase_flutter`), добавляется как прямая для явности использования в `pin_provider.dart`.

## Вне рамок (сознательно не делаем)

- Синхронизация PIN между устройствами одного аккаунта — PIN осознанно локален.
- Восстановление PIN без логаута (например, через email) — не нужно, логаут+логин уже решает проблему.
- Биометрия (Face ID / Touch ID) — не запрошено, можно добавить отдельной задачей позже, архитектура (secure storage + provider) это не блокирует.
- Блокировка при возврате из фона — явно исключено пользователем.
- Лимит попыток / временная блокировка после N неверных вводов — YAGNI для этого уровня защиты.
