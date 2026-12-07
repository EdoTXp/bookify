import 'dart:io';

import 'package:bookify/firebase_options.dart';
import 'package:bookify/src/bookify_app.dart';
import 'package:bookify/src/shared/providers/providers.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:localization/localization.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';

late final MobileAutomator native;

String get languageCode =>
    WidgetsBinding.instance.platformDispatcher.locale.languageCode;

void main() {
  patrolTest('Test E2E App with Patrol', ($) async {
    native = $.platformAutomator.mobile;

    await _initApp($);
    // Add Contacts to Firebase or Another Android Emulator Device
    if (await native.isVirtualDevice()) {
      await _createContactsForEmulator($);
    }
    await $.pumpAndSettle();
    await _configureApp($);
    await $.pumpAndSettle();
    await _testHomePage($);
    await $.pumpAndSettle();
    await _testBookcasePage($);
    await $.pumpAndSettle();
    await _testLoanPage($);
    await $.pumpAndSettle();
    await _testReadingsPage($);
    await $.pumpAndSettle();
    await _exitAccountAndFinalizeTest($);
  });
}

Future<void> _testerPop(PatrolIntegrationTester $) async {
  final NavigatorState navigator = $.tester.state(find.byType(Navigator));
  navigator.pop();
  await $.pumpAndSettle();
}

Future<void> _initApp(PatrolIntegrationTester $) async {
  final widgetsBinding = WidgetsBinding.instance;
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await initializeDateFormatting(Platform.localeName);

  Intl.defaultLocale = Platform.localeName;

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await $.pumpWidgetAndSettle(
    MultiProvider(
      providers: Providers.providers,
      child: const BookifyApp(),
    ),
  );
}

/// Creates a sample contact in the Android native Contacts app.
///
/// Opens the Google Contacts app, handles permissions, populates localized
/// name and phone fields, and saves the entry.
Future<void> _createContactsForEmulator(PatrolIntegrationTester $) async {
  if ($.isAndroid) {
    final androidPlatform = native.platform.android;

    // Open the native Google Contacts application
    await androidPlatform.openPlatformApp(
      androidAppId: 'com.google.android.contacts',
    );

    // Dismiss permission dialog if present
    if (await native.isPermissionDialogVisible()) {
      await native.denyPermission();
    }

    const contactIsCreatedSelector = AndroidSelector(
      textContains: 'Alex',
    );

    // Check if the contact already exists to avoid duplicates
    final contactViews = await androidPlatform.getNativeViews(
      contactIsCreatedSelector,
    );

    if (contactViews.roots.isNotEmpty) {
      // Contact already exists, return to the Bookify app
      await native.openApp();
      return;
    }

    // Tap the Floating Action Button (FAB) to create a new contact
    final createContactDescription = switch (languageCode) {
      'it' => 'Crea contatto',
      'pt' => 'Criar contato',
      _ => 'Create contact',
    };

    await androidPlatform.tap(
      AndroidSelector(
        contentDescription: createContactDescription,
      ),
    );
    await Future.delayed(const Duration(seconds: 3));

    // Enter contact name
    final nameLabel = switch (languageCode) {
      'it' => 'Nome',
      'pt' => 'Nome',
      _ => 'First name',
    };

    await androidPlatform.enterText(
      AndroidSelector(textContains: nameLabel),
      text: 'Alex',
      keyboardBehavior: .alternative,
    );
    await Future.delayed(const Duration(seconds: 3));

    // Resolve localized phone label
    final phoneLabel = switch (languageCode) {
      'it' => 'Telefono',
      'pt' => 'Telefone',
      _ => 'Phone',
    };

    final phoneTextViewSelector = AndroidSelector(
      textContains: phoneLabel,
    );

    final textViewViews = await androidPlatform.getNativeViews(
      phoneTextViewSelector,
    );

    // Tap label to expand/focus input area if available
    if (textViewViews.roots.isNotEmpty) {
      await androidPlatform.tap(phoneTextViewSelector);
    }

    // Check if an EditText containing '+1' exists on screen
    const plusOneSelector = AndroidSelector(
      textContains: '+1',
    );

    final plusOneViews = await androidPlatform.getNativeViews(plusOneSelector);

    // Dynamically select the input field: use '+1' if present, otherwise fall back to phoneLabel
    final phoneInputSelector = plusOneViews.roots.isNotEmpty
        ? plusOneSelector
        : phoneTextViewSelector;

    await androidPlatform.waitUntilVisible(phoneInputSelector);
    await androidPlatform.enterText(
      phoneInputSelector,
      text: '+1 212 855 4171',
      keyboardBehavior: KeyboardBehavior.alternative,
    );
    await Future.delayed(const Duration(seconds: 3));

    // Save the new contact
    final saveLabel = switch (languageCode) {
      'it' => 'Salva',
      'pt' => 'Salvar',
      _ => 'Save',
    };

    await androidPlatform.tap(AndroidSelector(textContains: saveLabel));
    await Future.delayed(const Duration(seconds: 3));

    // Return to the Bookify app after creating the contact
    await native.openApp();
  }
}

Future<void> _configureApp(PatrolIntegrationTester $) async {
  await _testOnboardingPage($);
  await _testLoginPage($);
  await _testReadingSettingsPages($);
}

Future<void> _testOnboardingPage(PatrolIntegrationTester $) async {
  if (await native.isPermissionDialogVisible()) {
    await native.grantPermissionWhenInUse();
  }

  //navigate onboarding.
  expect($(#Illustration1), findsOneWidget);
  expect($(#NextButton), findsOneWidget);

  await $(#NextButton).tap();

  expect($(#Illustration1), findsNothing);
  expect($(#Illustration2), findsOneWidget);
  expect($(#NextButton), findsOneWidget);

  await $(#NextButton).tap();

  expect($(#Illustration2), findsNothing);
  expect($(#Illustration3), findsOneWidget);
  expect($(#NextButton), findsOneWidget);

  await $(#NextButton).tap();

  expect($(#Illustration3), findsNothing);
  expect($(#Illustration4), findsOneWidget);
  expect($(#NextButton), findsOneWidget);

  await $(#NextButton).tap();

  expect($(#Illustration4), findsNothing);
  expect($(#NextButton), findsNothing);
}

Future<void> _testLoginPage(PatrolIntegrationTester $) async {
  expect($(#BookifyLogoImage), findsOneWidget);
  Platform.isAndroid
      ? expect($(#GoogleButton), findsOneWidget)
      : expect($(#AppleButton), findsOneWidget);
  expect($(#FacebookButton), findsOneWidget);

  await _tapOnNativeLoginButton($);
  await $.pumpAndSettle(duration: const Duration(seconds: 10));

  // If login successful, expect the page to be disposed.
  expect($(#GoogleButton), findsNothing);
  expect($(#AppleButton), findsNothing);
  expect($(#FacebookButton), findsNothing);
  expect($(#BookifyLogoImage), findsNothing);
}

Future<void> _tapOnNativeLoginButton(PatrolIntegrationTester $) async {
  if ($.isAndroid) {
    await $(#GoogleButton).tap();
    await $.pumpAndSettle(duration: const Duration(seconds: 5));

    const emailLoginSelector = AndroidSelector(
      textContains: '@', // indicates the email input field in Google login
    );

    await native.waitUntilVisible(emailLoginSelector);
    await native.tap(emailLoginSelector);

    // Only for Firebase Test lab
    final agreeText = switch (languageCode) {
      'it' => 'Accetta e condividi',
      'pt' => 'Concordar e compartilhar',
      _ => 'Agree and share',
    };

    final agreeButtonSelector = AndroidSelector(textContains: agreeText);

    try {
      // Tap on Agree and Share Google Account Button
      await native.waitUntilVisible(
        agreeButtonSelector,
        timeout: const Duration(seconds: 4),
      );
      await native.tap(agreeButtonSelector);
    } catch (e) {
      // If the button is not found, it means the account is already logged in and no action is needed.
      debugPrint(
        'Agree and Share button not found. Assuming account is already logged in.',
      );
    }
  } else if ($.isIOS) {
    await $(#FacebookButton).tap();
    await $.pumpAndSettle(duration: const Duration(seconds: 5));

    final continueAsText = switch (languageCode) {
      'it' => 'Continua come',
      'pt' => 'Continuar como',
      _ => 'Continue as',
    };

    final facebookLoginSelector = IOSSelector(
      textContains: continueAsText,
      elementType: IOSElementType.button,
    );

    await native.waitUntilVisible(facebookLoginSelector);
    await native.tap(facebookLoginSelector);
  }
}

Future<void> _testReadingSettingsPages(PatrolIntegrationTester $) async {
  // navigate to reading calculate page
  expect($(#LateCalculateReadingButton), findsOneWidget);

  await $(#LateCalculateReadingButton).tap();
  await $.pumpAndSettle();

  expect($(#LateCalculateReadingButton), findsNothing);

  // navigate to hour reading calculate
  expect($(#LateCalculateHourButton), findsOneWidget);
  await $(#LateCalculateHourButton).tap();
  await $.pumpAndSettle();
  expect($(#LateCalculateHourButton), findsNothing);
}

Future<void> _testHomePage(PatrolIntegrationTester $) async {
  await _avoidErrorStateOnHomePage($);

  expect($(#AnimatedSearchBar), findsOneWidget);
  expect($(#SearchBar), findsOneWidget);
  expect($(#BooksGridView), findsOneWidget);
  expect($(#BookWidget), findsWidgets);
  expect($(#SearchTypeButton), findsOneWidget);

  const bookTitle = 'Harry Potter';
  final bookRegExp = RegExp(bookTitle, caseSensitive: false);

  await _searchTitleBookWithRetryOnError($, title: bookTitle);

  expect($(#BooksGridView), findsOneWidget);
  expect($(#BookWidget), findsWidgets);

  // tap on first book and open book detail
  await $(
    find.byWidgetPredicate(
      (widget) =>
          widget is Tooltip &&
          widget.message != null &&
          bookRegExp.hasMatch(widget.message!),
    ),
  ).tap();
  await $.pumpAndSettle(duration: const Duration(seconds: 2));

  expect($(Icons.bookmark_border), findsOneWidget);
  expect($(#InsertOrRemoveBookButton), findsOneWidget);
  expect($('add-button'.i18n()), findsOneWidget);

  // Add book to my books bookcase
  await $(#InsertOrRemoveBookButton).tap();
  await $.pumpAndSettle();

  expect($(Icons.bookmark), findsOneWidget);
  expect($(#InsertOrRemoveBookButton), findsOneWidget);
  expect($('remove-button'.i18n()), findsOneWidget);

  // Back to home page
  await _testerPop($);
}

Future<void> _testBookcasePage(PatrolIntegrationTester $) async {
  // Navigate to Bookcase PageView
  await $('bookcases-label'.i18n()).tap();
  await $.pumpAndSettle();

  // Open bookcase insertion page
  expect($(#BookcaseEmptyState), findsOneWidget);

  await $(#BookcaseEmptyState).tap();
  await $.pumpAndSettle();

  expect($(#BookcaseNameTextFormField), findsOneWidget);
  expect($(#BookcaseDescriptionTextFormField), findsOneWidget);
  expect($(#BookcaseColorTextFormField), findsOneWidget);
  expect($(#ConfirmBookcaseInsertionButton), findsOneWidget);

  //Create new bookcase
  await $(#BookcaseNameTextFormField).enterText('Estante A');
  await $.pumpAndSettle();
  await $(#BookcaseDescriptionTextFormField).enterText(
    'Ficção Literária Literatura e Ficção',
  );
  await $.pumpAndSettle();
  await $(#ConfirmBookcaseInsertionButton).tap();
  await $.pumpAndSettle(duration: const Duration(seconds: 4));

  // Back to bookcase page and check if bookcase is created
  expect($(#BookcaseLoadedState), findsOneWidget);
  expect($(#BookcaseWidget), findsOneWidget);

  // Open bookcase Widget
  await $(#BookcaseWidget).tap();
  await $.pumpAndSettle();

  expect($('Estante A'), findsOneWidget);
  expect($('Ficção Literária Literatura e Ficção'), findsOneWidget);

  final booksEmptyTextLabel = '0 ${'books-label'.i18n()}';
  expect($(booksEmptyTextLabel), findsOneWidget);
  expect($(#BookcaseDetailBooksEmptyState), findsOneWidget);

  // Insert book to bookcase
  await $(#ItemEmptyStateButton).tap();
  await $.pumpAndSettle();

  expect($(#BookcaseBooksInsertionLoadedStateWidget), findsOneWidget);
  expect($(#BookInsertionWidget), findsOneWidget);

  await $(#BookInsertionWidget).tap();
  await $.pumpAndSettle();
  await $(#ConfirmBookIconButton).tap();
  await $.pumpAndSettle();

  final bookAddedTextLabel = '1 ${'book-label'.i18n()}';
  expect($(bookAddedTextLabel), findsOneWidget);
  await $.pumpAndSettle();

  // Back to bookcase page
  await _testerPop($);
}

Future<void> _insertBookPicker(PatrolIntegrationTester $) async {
  expect($(#BookcaseBookSwitch), findsOneWidget);
  await $(#BookcaseBookSwitch).tap();
  await $.pumpAndSettle();

  expect($(#BookSelectorWidget), findsOneWidget);

  await $(#BookWidget).tap();
  await $.pumpAndSettle();

  expect($(#BookWidget), findsNothing);
  expect($(#SelectedBookWidget), findsOneWidget);

  await $(#ConfirmIconButton).tap();
  await $.pumpAndSettle();
}

Future<void> setDurationOfLoan(PatrolIntegrationTester $) async {
  final int todayInicialLoan = DateTime.now().day;

  // Set loan date and devolution date
  await $(#LoanDateTextFormField).tap();
  await $.pumpAndSettle();

  await $('$todayInicialLoan').tap();
  await $.pumpAndSettle();

  await $('OK').tap();
  await $.pumpAndSettle();

  await $(#DevolutionDateTextFormField).tap();
  await $.pumpAndSettle();

  final int devolutionLoanDay;

  /* If today is the last day of the month,
   the devolution date will be the first day of the next month
  */
  if (todayInicialLoan >= 29) {
    await $(find.byTooltip('next-month-tooltip'.i18n())).tap();
    await $.pumpAndSettle();
    devolutionLoanDay = 1;
  } else {
    devolutionLoanDay = todayInicialLoan + 1;
  }

  await $('$devolutionLoanDay').tap();
  await $.pumpAndSettle();

  await $('OK').tap();
  await $.pumpAndSettle();
}

Future<void> _testLoanPage(PatrolIntegrationTester $) async {
  // Go to Loan Page
  await $(#LoanTabView).tap();
  await $.pumpAndSettle();

  // Insert new loan
  expect($(#LoanEmptyState), findsOneWidget);
  await $(#LoanEmptyState).tap();
  await $.pumpAndSettle();

  // Insert book for loan
  await $(#EmptyBookButtonWidget).tap();
  await $.pumpAndSettle();

  await _insertBookPicker($);
  expect($(#SelectedBookButtonWidget), findsOneWidget);

  // Insert contact for loan
  expect($(#EmptyContactButtonWidget), findsOneWidget);
  await $(#EmptyContactButtonWidget).tap();

  if (await native.isPermissionDialogVisible()) {
    await native.grantPermissionWhenInUse();
  }

  expect($(#ContactsPickerLoadedStateWidget), findsOneWidget);
  expect($(#ContactWidget), findsWidgets);

  final firstContact = $(#ContactWidget).evaluate().first;
  await $((firstContact.widget)).tap();
  await $.pumpAndSettle();

  await $(#ContactConfirmButton).tap();
  await $.pumpAndSettle();

  expect($(#EmptyContactButtonWidget), findsNothing);
  expect($(#ContactCircleAvatar), findsOneWidget);

  // Insert observation for loan
  await $(#ObservationTextFormField).enterText('Amigo');
  await $.pumpAndSettle();

  // Insert dates for loan
  await setDurationOfLoan($);

  // Confirm loan
  await $(#ConfirmLoanButton).tap();
  await $.pumpAndSettle(duration: const Duration(seconds: 4));

  // Open Loan Detail
  expect($(#LoanLoadedState), findsOneWidget);
  expect($(#LoanWidget), findsOneWidget);

  await $(#LoanWidget).tap();
  await $.pumpAndSettle();
  expect($(#LoanDetailLoadedState), findsOneWidget);

  // Finalize Loan
  await $(#FinishLoanButton).tap();
  await $.pumpAndSettle();

  await $(#ConfirmDialogButton).tap();
  await $.pumpAndSettle();

  expect($(#LoanDetailLoadedState), findsNothing);
  expect($(#LoanEmptyState), findsOneWidget);
}

Future<void> _testReadingsPage(PatrolIntegrationTester $) async {
  // Navigate to Readings PageView
  await $('readings-label'.i18n()).tap();
  await $.pumpAndSettle();
  expect($(#ReadingsEmptyState), findsOneWidget);

  // Get book and insert new reading
  await $(#ReadingsEmptyState).tap();
  await $.pumpAndSettle();
  await _insertBookPicker($);

  // Add pages to reading if the book has no page count defined
  if ($(#PageCountField).exists) {
    await $(#PageCountField).enterText('100');
    await $.pumpAndSettle();

    expect($('100'), findsOneWidget);
  }

  await $(#AddReadingButton).tap();
  await $.pumpAndSettle(duration: const Duration(seconds: 4));

  expect($(#ReadingsLoadedState), findsOneWidget);
  expect($(#ReadingWidget), findsOneWidget);

  // Expect to find a new reading
  expect($('0%'), findsOneWidget);

  // Open Reading Detail
  await $(#ReadingWidget).tap();
  await $.pumpAndSettle();

  // Open Reading Timer
  await $(#ContinueReadingButton).tap();
  await $.pumpAndSettle();

  // Finalize reading
  await $(#EndTimerButton).tap();
  await $.pumpAndSettle();
  await $(#OkDialogButton).tap();
  await $.pumpAndSettle();

  // Update reading pages
  await $.tester.drag(
    $(#ReadingSlider),
    const Offset(200, 0),
  );
  await $.pumpAndSettle();

  // Confirm finish Reading
  await $(#FinishReadingButton).tap();
  await $.pumpAndSettle();
  await $(#ConfirmDialogButton).tap();
  await $.pumpAndSettle(duration: const Duration(seconds: 4));

  expect($(#ReadingsEmptyState), findsOneWidget);
  expect($(#ReadingWidget), findsNothing);

  // Expect to find a updated reading
  expect($('0%'), findsNothing);
}

Future<void> _exitAccountAndFinalizeTest(PatrolIntegrationTester $) async {
  // Navigate to Profile Page
  await $('profile-label'.i18n()).tap();
  await $.pumpAndSettle();

  expect($(#ProfileImage), findsOneWidget);
  expect($(#UserName), findsOneWidget);
  expect($(#UserInformationRow), findsOneWidget);
  expect($(#SettingsTextIconButton), findsOneWidget);
  expect($(#NotificationTextIconButton), findsOneWidget);
  expect($(#PoliciesTextIconButton), findsOneWidget);
  expect($(#AboutTextIconButton), findsOneWidget);
  expect($(#ExitTextIconButton), findsOneWidget);

  // Tap on Exit Text Button and confirm the Action Dialog
  await $(#ExitTextIconButton).tap();
  await $(#ConfirmDialogButton).tap();
  await $.pumpAndSettle(duration: const Duration(seconds: 4));

  // Expect the app to be on the Login page
  expect($(#BookifyLogoImage), findsOneWidget);

  Platform.isAndroid
      ? expect($(#GoogleButton), findsOneWidget)
      : expect($(#AppleButton), findsOneWidget);
  expect($(#FacebookButton), findsOneWidget);
}

/// Searches for a book by [title] and handles API failures by retrying
Future<void> _searchTitleBookWithRetryOnError(
  PatrolIntegrationTester $, {
  required String title,
}) async {
  while (true) {
    // Open search options and select ISBN type
    await $(#SearchTypeButton).tap();
    await $.pumpAndSettle();

    expect($(#TitleSearchTypeButton), findsOneWidget);
    expect($(#AuthorSearchTypeButton), findsOneWidget);
    expect($(#CategorySearchTypeButton), findsOneWidget);
    expect($(#PublisherSearchTypeButton), findsOneWidget);
    expect($(#ISBNSearchTypeButton), findsOneWidget);

    /* await $(#ISBNSearchTypeButton).tap();
    await $.pumpAndSettle();*/

    expect($('enter-title-label'.i18n()), findsOneWidget);

    // Enter the title and trigger search action
    await $(#SearchBar).enterText(
      title,
      hideKeyboard: false,
    );
    await $.tester.testTextInput.receiveAction(TextInputAction.done);
    await $.pumpAndSettle();

    // Exit loop if the search succeeded
    if (!$(#BookErrorStateWidget).exists) {
      return;
    }

    // Clear error state before trying again
    await _avoidErrorStateOnHomePage($);
  }
}

/// Handles initial error states on the home page by tapping the retry button
Future<void> _avoidErrorStateOnHomePage(PatrolIntegrationTester $) async {
  while ($(#BookErrorStateWidget).exists) {
    await $(#InfoItemStateWidgetButton).tap();
    await $.pumpAndSettle();
  }
}
