import 'package:app_flutter/app/theme/app_theme.dart';
import 'package:app_flutter/shared/presentation/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _harness(Widget child, {ThemeMode mode = ThemeMode.light}) =>
    MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      themeAnimationDuration: Duration.zero,
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  group('DS-2 Group 2 — Selection Controls', () {
    testWidgets('DsSelect opens bottom sheet and returns selected option', (
      tester,
    ) async {
      String? picked;
      await tester.pumpWidget(
        _harness(
          Padding(
            padding: const EdgeInsets.all(16),
            child: DsSelect<String>(
              label: 'Country',
              placeholder: 'Select country',
              options: const [
                DsSelectOption(value: 'BR', label: 'Brazil', subtitle: 'BRL'),
                DsSelectOption(value: 'US', label: 'United States'),
              ],
              onChanged: (value) => picked = value,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Select country'));
      await tester.pumpAndSettle();
      expect(find.text('Brazil'), findsOneWidget);

      await tester.tap(find.text('Brazil'));
      await tester.pumpAndSettle();
      expect(picked, 'BR');
    });

    testWidgets('DsCheckbox, DsRadioButton and DsSwitch toggle states', (
      tester,
    ) async {
      bool? checked = false;
      String? radio = 'a';
      bool switched = false;

      await tester.pumpWidget(
        _harness(
          StatefulBuilder(
            builder: (_, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DsCheckbox(
                  value: checked,
                  tristate: true,
                  label: 'Security alerts',
                  description: 'Notify on new device',
                  onChanged: (v) => setState(() => checked = v),
                ),
                DsRadioButton<String>(
                  value: 'b',
                  groupValue: radio,
                  label: 'Express',
                  description: '1–2 days',
                  onChanged: (v) => setState(() => radio = v),
                ),
                DsSwitch(
                  value: switched,
                  label: 'Biometric unlock',
                  description: 'Require Face ID',
                  onChanged: (v) => setState(() => switched = v),
                ),
              ],
            ),
          ),
          mode: ThemeMode.dark,
        ),
      );

      await tester.tap(find.text('Security alerts'));
      await tester.pump();
      expect(checked, isTrue);

      await tester.tap(find.text('Security alerts'));
      await tester.pump();
      expect(checked, isNull);

      await tester.tap(find.text('Express'));
      await tester.pump();
      expect(radio, 'b');

      await tester.tap(find.text('Biometric unlock'));
      await tester.pump();
      expect(switched, isTrue);
    });
  });

  group('DS-2 Group 3 — Data & Content', () {
    testWidgets(
      'DsCard, DsListItem, DsAvatar, DsBadge, DsChip, DsDivider and DsAccordion render and interact',
      (tester) async {
        var chipTapped = false;
        var removed = false;
        var expanded = false;

        await tester.pumpWidget(
          _harness(
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DsCard(
                    variant: DsCardVariant.elevated,
                    eyebrow: 'ACCOUNT',
                    title: 'Security',
                    subtitle: 'Manage active devices',
                    badge: const DsBadge(
                      label: 'Current',
                      tone: DsBadgeTone.primary,
                      showDot: true,
                    ),
                    child: Column(
                      children: [
                        DsListItem(
                          leading: const DsAvatar(
                            semanticLabel: 'Alex Silva',
                            initials: 'AS',
                            size: DsAvatarSize.lg,
                            tone: DsAvatarTone.primary,
                            status: DsAvatarStatus.online,
                          ),
                          title: 'Alex Silva',
                          subtitle: 'alex@example.org',
                          trailing: const DsBadge.counter(count: 120),
                          onTap: () {},
                        ),
                        const DsDivider(
                          variant: DsDividerVariant.inset,
                          insetIndent: 64,
                        ),
                        const DsDivider(label: 'OR'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      DsChip(
                        label: 'Active',
                        selected: true,
                        onTap: () => chipTapped = true,
                      ),
                      DsChip(
                        label: 'Tag',
                        variant: DsChipVariant.input,
                        removeTooltip: 'Remove tag',
                        onRemove: () => removed = true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DsAccordion(
                    title: 'Details',
                    meta: '2 items',
                    onExpansionChanged: (v) => expanded = v,
                    child: const Text('Expanded body'),
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('AS'), findsOneWidget);
        expect(find.text('99+'), findsOneWidget);
        expect(find.text('OR'), findsOneWidget);

        await tester.tap(find.text('Active'));
        await tester.tap(find.byIcon(Icons.close));
        await tester.tap(find.text('Details'));
        await tester.pumpAndSettle();

        expect(chipTapped, isTrue);
        expect(removed, isTrue);
        expect(expanded, isTrue);
        expect(find.text('Expanded body'), findsOneWidget);
      },
    );
  });

  group('DS-2 Group 4 — Feedback', () {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('default toast reuses the Alert info icon in ${mode.name}', (
        tester,
      ) async {
        await tester.pumpWidget(
          _harness(
            Builder(
              builder: (context) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const DsAlert(message: 'Information'),
                  DsButton(
                    label: 'Show toast',
                    onPressed: () => showDsSnackBar(
                      context,
                      message: 'Link copied to clipboard',
                    ),
                  ),
                ],
              ),
            ),
            mode: mode,
          ),
        );
        await tester.tap(find.text('Show toast'));
        await tester.pumpAndSettle();

        final iconFinder = find.descendant(
          of: find.byType(DsSnackbarContent),
          matching: find.byIcon(Icons.info_outline),
        );
        expect(iconFinder, findsOneWidget);
        final colors = tester.element(iconFinder).dsColors;
        expect(tester.widget<Icon>(iconFinder).color, colors.primaryInverse);
        expect(find.text('Link copied to clipboard'), findsOneWidget);
      });
    }

    testWidgets(
      'DsAlert, DsSnackbar, DsLoadingIndicator, DsProgressIndicator, DsSkeleton, DsEmptyState and DsErrorState',
      (tester) async {
        var dismissed = false;
        var retried = false;

        await tester.pumpWidget(
          _harness(
            Builder(
              builder: (context) => SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    DsAlert(
                      tone: DsAlertTone.error,
                      title: 'Connection failed',
                      message: 'Check your network.',
                      actionLabel: 'Retry',
                      onAction: () => retried = true,
                      onDismiss: () => dismissed = true,
                      dismissTooltip: 'Close alert',
                    ),
                    const SizedBox(height: 12),
                    const DsLoadingIndicator(
                      size: DsLoadingSize.lg,
                      stacked: true,
                      label: 'Loading account...',
                    ),
                    const SizedBox(height: 12),
                    const DsProgressIndicator(
                      value: 0.75,
                      tone: DsProgressTone.success,
                      label: 'Upload',
                      valueText: '75%',
                    ),
                    const SizedBox(height: 12),
                    const DsSkeleton(variant: DsSkeletonVariant.card),
                    const DsEmptyState(
                      title: 'No sessions',
                      description: 'Nothing here yet.',
                    ),
                    DsErrorState(
                      title: 'Service unavailable',
                      description: 'Try again later.',
                      code: 'HTTP 503',
                      actions: DsButton(
                        label: 'Show toast',
                        onPressed: () => showDsSnackBar(
                          context,
                          message: 'Profile saved.',
                          tone: DsSnackbarTone.success,
                          actionLabel: 'Undo',
                          onAction: () {},
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            mode: ThemeMode.dark,
          ),
        );

        await tester.tap(find.text('Retry'));
        await tester.tap(find.bySemanticsLabel('Close alert'));
        expect(retried, isTrue);
        expect(dismissed, isTrue);

        // Verify Doop Alert geometry, typography and underlined action link.
        final alertFinder = find.byType(DsAlert);
        final alertContainer = tester.widget<Container>(
          find
              .descendant(of: alertFinder, matching: find.byType(Container))
              .first,
        );
        expect(
          alertContainer.padding,
          const EdgeInsets.symmetric(
            vertical: DsSpacing.s3,
            horizontal: DsSpacing.s4,
          ),
        );
        final alertColors = tester.element(alertFinder).dsColors;
        final retryText = tester.widget<Text>(find.text('Retry'));
        expect(retryText.style?.color, alertColors.onErrorContainer);
        expect(retryText.style?.decoration, TextDecoration.underline);
        final closeIcon = tester.widget<Icon>(
          find.descendant(of: alertFinder, matching: find.byIcon(Icons.close)),
        );
        expect(closeIcon.size, 15);

        await tester.ensureVisible(find.text('Show toast'));
        await tester.tap(find.text('Show toast'));
        await tester.pump();
        expect(find.text('Profile saved.'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);
      },
    );
  });

  group('DS-2 Group 5 — Navigation & Containers', () {
    testWidgets(
      'DsAppBar, DsBottomNavigation, DsTabs, DsDialog, DsBottomSheet and DsMenu',
      (tester) async {
        var navIndex = 0;
        var tabValue = 'light';
        bool? dialogConfirmed;
        String? menuPicked;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: StatefulBuilder(
              builder: (context, setState) => Scaffold(
                appBar: const DsAppBar(title: 'Profile', subtitle: 'Account'),
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DsTabs<String>(
                        variant: DsTabsVariant.segmented,
                        selectedValue: tabValue,
                        items: const [
                          DsTabItem(value: 'light', label: 'Light'),
                          DsTabItem(value: 'dark', label: 'Dark'),
                          DsTabItem(value: 'auto', label: 'Auto'),
                        ],
                        onChanged: (v) => setState(() => tabValue = v),
                      ),
                      const SizedBox(height: 12),
                      DsTabs<String>(
                        variant: DsTabsVariant.underline,
                        selectedValue: tabValue,
                        items: const [
                          DsTabItem(value: 'light', label: 'Tab 1'),
                          DsTabItem(value: 'dark', label: 'Tab 2'),
                        ],
                        onChanged: (v) => setState(() => tabValue = v),
                      ),
                      const SizedBox(height: 12),
                      DsButton(
                        label: 'Open dialog',
                        onPressed: () async {
                          final ok = await showDsConfirmDialog(
                            context,
                            tone: DsDialogTone.destructive,
                            title: 'Sign out?',
                            message: 'You will need to sign in again.',
                            confirmLabel: 'Sign out',
                            cancelLabel: 'Cancel',
                          );
                          setState(() => dialogConfirmed = ok);
                        },
                      ),
                      const SizedBox(height: 8),
                      DsButton(
                        label: 'Open sheet',
                        variant: DsButtonVariant.outline,
                        onPressed: () => showDsBottomSheet<void>(
                          context,
                          title: 'Options',
                          content: const Text('Sheet body'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DsMenu<String>(
                        items: const [
                          DsMenuItem(
                            value: 'edit',
                            label: 'Edit',
                            icon: Icons.edit_outlined,
                            selected: true,
                          ),
                          DsMenuItem(
                            value: 'delete',
                            label: 'Delete',
                            icon: Icons.delete_outline,
                            destructive: true,
                          ),
                        ],
                        onSelected: (v) => setState(() => menuPicked = v),
                      ),
                    ],
                  ),
                ),
                bottomNavigationBar: DsBottomNavigation(
                  selectedIndex: navIndex,
                  onSelected: (i) => setState(() => navIndex = i),
                  destinations: const [
                    DsNavDestination(icon: Icons.home_outlined, label: 'Home'),
                    DsNavDestination(
                      icon: Icons.person_outline,
                      label: 'Profile',
                      showBadge: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Dark'));
        await tester.pump();
        expect(tabValue, 'dark');

        await tester.tap(find.text('Delete'));
        await tester.pump();
        expect(menuPicked, 'delete');

        await tester.tap(find.text('Profile').last);
        await tester.pump();
        expect(navIndex, 1);

        await tester.tap(find.text('Open dialog'));
        await tester.pumpAndSettle();
        expect(find.text('Sign out?'), findsOneWidget);
        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();
        expect(dialogConfirmed, isTrue);

        await tester.tap(find.text('Open sheet'));
        await tester.pumpAndSettle();
        expect(find.text('Sheet body'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Close'));
        await tester.pumpAndSettle();
        expect(find.text('Sheet body'), findsNothing);
      },
    );

    testWidgets(
      'DsBottomNavigation preserves full system bottom inset on Android and trims on iOS',
      (tester) async {
        Future<EdgeInsets> measurePadding(TargetPlatform platform) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light.copyWith(platform: platform),
              themeAnimationDuration: Duration.zero,
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(390, 844),
                  padding: EdgeInsets.only(bottom: 48),
                ),
                child: Scaffold(
                  bottomNavigationBar: DsBottomNavigation(
                    selectedIndex: 0,
                    onSelected: (_) {},
                    destinations: const [
                      DsNavDestination(
                        icon: Icons.home_outlined,
                        label: 'Home',
                      ),
                      DsNavDestination(
                        icon: Icons.person_outline,
                        label: 'Profile',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          final paddingWidget = tester.widget<Padding>(
            find
                .descendant(
                  of: find.byType(DsBottomNavigation),
                  matching: find.byType(Padding),
                )
                .first,
          );
          return paddingWidget.padding.resolve(TextDirection.ltr);
        }

        final androidPadding = await measurePadding(TargetPlatform.android);
        final iosPadding = await measurePadding(TargetPlatform.iOS);

        expect(androidPadding.bottom, 56.0);
        expect(iosPadding.bottom, 20.0);
      },
    );

    testWidgets(
      'DsIconBox, DsSectionHeader, DsLink, DsButton destructiveText, DsAvatar.initialsFrom and DsSkeleton variants',
      (tester) async {
        var linkTapped = false;
        var signOutTapped = false;

        expect(DsAvatar.initialsFrom(null), isNull);
        expect(DsAvatar.initialsFrom('   '), isNull);
        expect(DsAvatar.initialsFrom('Alex'), 'AL');
        expect(DsAvatar.initialsFrom('Alex Silva'), 'AS');
        expect(DsAvatar.initialsFrom('😀 Silva'), '😀S');

        await tester.pumpWidget(
          _harness(
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const DsSectionHeader(
                    title: 'Security',
                    subtitle: 'Manage active devices',
                  ),
                  const Row(
                    children: [
                      DsIconBox(icon: Icons.lock_outline),
                      DsIconBox(
                        icon: Icons.shield_outlined,
                        tone: DsIconBoxTone.primary,
                      ),
                      DsIconBox.hero(
                        icon: Icons.check_circle_outline,
                        tone: DsIconBoxTone.success,
                      ),
                    ],
                  ),
                  DsLink(
                    label: 'Forgot password?',
                    onTap: () => linkTapped = true,
                  ),
                  DsButton(
                    label: 'Sign Out',
                    variant: DsButtonVariant.destructiveText,
                    fullWidth: true,
                    onPressed: () => signOutTapped = true,
                  ),
                  const DsLoadingIndicator(
                    size: DsLoadingSize.sm,
                    tone: DsLoadingTone.inverse,
                    label: 'Syncing...',
                  ),
                  const DsSkeleton(variant: DsSkeletonVariant.text),
                  const DsSkeleton(variant: DsSkeletonVariant.row),
                  const DsSkeleton(variant: DsSkeletonVariant.rect),
                ],
              ),
            ),
            mode: ThemeMode.dark,
          ),
        );

        final linkBox = tester.getRect(find.byType(DsLink));
        expect(linkBox.height, greaterThanOrEqualTo(DsSizes.touchTargetMin));

        await tester.tap(find.text('Forgot password?'));
        await tester.tap(find.text('Sign Out'));
        expect(linkTapped, isTrue);
        expect(signOutTapped, isTrue);
      },
    );

    testWidgets(
      'DsAvatar scales diameter, initials typography and status dot across xs..xxl',
      (tester) async {
        const specs = [
          _AvatarSpec(
            size: DsAvatarSize.xs,
            diameter: DsSizes.avatarXs,
            fontSize: 10.0,
            letterSpacing: -0.1,
            dotSize: 8.0,
            dotBorder: 1.5,
            dotOffset: 0.0,
          ),
          _AvatarSpec(
            size: DsAvatarSize.sm,
            diameter: DsSizes.avatarSm,
            fontSize: 12.0,
            letterSpacing: -0.12,
            dotSize: 8.0,
            dotBorder: 1.5,
            dotOffset: 0.0,
          ),
          _AvatarSpec(
            size: DsAvatarSize.md,
            diameter: DsSizes.avatarMd,
            fontSize: 14.0,
            letterSpacing: -0.14,
            dotSize: 10.0,
            dotBorder: 2.0,
            dotOffset: 0.0,
          ),
          _AvatarSpec(
            size: DsAvatarSize.lg,
            diameter: DsSizes.avatarLg,
            fontSize: 16.0,
            letterSpacing: -0.16,
            dotSize: 10.0,
            dotBorder: 2.0,
            dotOffset: 0.0,
          ),
          _AvatarSpec(
            size: DsAvatarSize.xl,
            diameter: DsSizes.avatarXl,
            fontSize: 20.0,
            letterSpacing: -0.2,
            dotSize: 14.0,
            dotBorder: 2.5,
            dotOffset: 2.0,
          ),
          _AvatarSpec(
            size: DsAvatarSize.xxl,
            diameter: DsSizes.avatarXxl,
            fontSize: 30.0,
            letterSpacing: -0.6,
            dotSize: 18.0,
            dotBorder: 3.0,
            dotOffset: 4.0,
          ),
        ];

        for (final spec in specs) {
          await tester.pumpWidget(
            _harness(
              Center(
                child: DsAvatar(
                  semanticLabel: 'Alex Silva',
                  initials: 'AS',
                  size: spec.size,
                  tone: DsAvatarTone.primary,
                  status: DsAvatarStatus.online,
                ),
              ),
            ),
          );

          final avatarRect = tester.getSize(find.byType(DsAvatar));
          expect(avatarRect.width, spec.diameter, reason: '${spec.size}');
          expect(avatarRect.height, spec.diameter, reason: '${spec.size}');

          final text = tester.widget<Text>(find.text('AS'));
          expect(text.style?.fontSize, spec.fontSize, reason: '${spec.size}');
          expect(
            text.style?.letterSpacing,
            closeTo(spec.letterSpacing, 0.001),
            reason: '${spec.size}',
          );

          final positioned = tester.widget<Positioned>(
            find.descendant(
              of: find.byType(DsAvatar),
              matching: find.byType(Positioned),
            ),
          );
          expect(positioned.right, spec.dotOffset, reason: '${spec.size}');
          expect(positioned.bottom, spec.dotOffset, reason: '${spec.size}');

          final dotFinder = find.descendant(
            of: find.byType(Positioned),
            matching: find.byType(Container),
          );
          final dotContainer = tester.widget<Container>(dotFinder);
          final dotDecoration = dotContainer.decoration! as BoxDecoration;
          final dotBorder = dotDecoration.border! as Border;
          expect(dotBorder.top.width, spec.dotBorder, reason: '${spec.size}');
          expect(
            tester.getSize(dotFinder).width,
            spec.dotSize,
            reason: '${spec.size}',
          );
        }

        // customDiameter preserves proportional initials while matching dot thresholds.
        await tester.pumpWidget(
          _harness(
            const Center(
              child: DsAvatar(
                semanticLabel: 'Custom',
                initials: 'CU',
                customDiameter: 100,
                status: DsAvatarStatus.busy,
              ),
            ),
          ),
        );
        final customText = tester.widget<Text>(find.text('CU'));
        expect(customText.style?.fontSize, closeTo(36, 0.001));
        expect(tester.getSize(find.byType(DsAvatar)).width, 100);
        final customDotFinder = find.descendant(
          of: find.byType(Positioned),
          matching: find.byType(Container),
        );
        expect(tester.getSize(customDotFinder).width, 18);
      },
    );
  });
}

class _AvatarSpec {
  const _AvatarSpec({
    required this.size,
    required this.diameter,
    required this.fontSize,
    required this.letterSpacing,
    required this.dotSize,
    required this.dotBorder,
    required this.dotOffset,
  });

  final DsAvatarSize size;
  final double diameter;
  final double fontSize;
  final double letterSpacing;
  final double dotSize;
  final double dotBorder;
  final double dotOffset;
}
