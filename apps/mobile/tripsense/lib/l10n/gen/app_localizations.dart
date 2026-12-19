import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'TripSense'**
  String get appName;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get commonLogout;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get commonLoading;

  /// No description provided for @commonEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get commonEmpty;

  /// No description provided for @navExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// No description provided for @navTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get navTrips;

  /// No description provided for @navAiPlanner.
  ///
  /// In en, this message translates to:
  /// **'Planner'**
  String get navAiPlanner;

  /// No description provided for @navCommunity.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get navCommunity;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @errNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Please check your network.'**
  String get errNetwork;

  /// No description provided for @errTimeout.
  ///
  /// In en, this message translates to:
  /// **'The request took too long. Please try again.'**
  String get errTimeout;

  /// No description provided for @errUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get errUnauthorized;

  /// No description provided for @errForbidden.
  ///
  /// In en, this message translates to:
  /// **'Your account is not activated or has been suspended.'**
  String get errForbidden;

  /// No description provided for @errNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find what you were looking for.'**
  String get errNotFound;

  /// No description provided for @errConflict.
  ///
  /// In en, this message translates to:
  /// **'This already exists. Please check and try again.'**
  String get errConflict;

  /// No description provided for @errValidation.
  ///
  /// In en, this message translates to:
  /// **'Some information is invalid. Please check and try again.'**
  String get errValidation;

  /// No description provided for @errRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment.'**
  String get errRateLimited;

  /// No description provided for @errServer.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side. Please try again later.'**
  String get errServer;

  /// No description provided for @errUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errUnknown;

  /// No description provided for @errIncident.
  ///
  /// In en, this message translates to:
  /// **'Reference: {id}'**
  String errIncident(String id);

  /// No description provided for @errBadCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password.'**
  String get errBadCredentials;

  /// No description provided for @errWebOnlyRole.
  ///
  /// In en, this message translates to:
  /// **'This account is managed on the TripSense website. Please sign in there.'**
  String get errWebOnlyRole;

  /// No description provided for @authWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to TripSense'**
  String get authWelcomeTitle;

  /// No description provided for @authWelcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plan your trip day by day and keep it in one place.'**
  String get authWelcomeSubtitle;

  /// No description provided for @authLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authLoginTitle;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authLoginButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authLoginButton;

  /// No description provided for @authContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get authContinue;

  /// No description provided for @authPasswordStepTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter password'**
  String get authPasswordStepTitle;

  /// No description provided for @authChangeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get authChangeEmail;

  /// No description provided for @tripLinkAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to a trip'**
  String get tripLinkAdd;

  /// No description provided for @tripLinkLinked.
  ///
  /// In en, this message translates to:
  /// **'In a trip'**
  String get tripLinkLinked;

  /// No description provided for @tripLinkRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from trip'**
  String get tripLinkRemove;

  /// No description provided for @tripLinkRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this booking from its trip?'**
  String get tripLinkRemoveTitle;

  /// No description provided for @tripLinkNoTrips.
  ///
  /// In en, this message translates to:
  /// **'You do not have a trip yet. Create one first.'**
  String get tripLinkNoTrips;

  /// No description provided for @reviewHelpful.
  ///
  /// In en, this message translates to:
  /// **'Helpful'**
  String get reviewHelpful;

  /// No description provided for @reviewCompanionTitle.
  ///
  /// In en, this message translates to:
  /// **'Who did you go with?'**
  String get reviewCompanionTitle;

  /// No description provided for @reviewHighlightsTitle.
  ///
  /// In en, this message translates to:
  /// **'What stood out? (up to 5)'**
  String get reviewHighlightsTitle;

  /// No description provided for @reviewTagSolo.
  ///
  /// In en, this message translates to:
  /// **'Solo'**
  String get reviewTagSolo;

  /// No description provided for @reviewTagCouple.
  ///
  /// In en, this message translates to:
  /// **'Couple'**
  String get reviewTagCouple;

  /// No description provided for @reviewTagFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get reviewTagFamily;

  /// No description provided for @reviewTagFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get reviewTagFriends;

  /// No description provided for @reviewTagBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get reviewTagBusiness;

  /// No description provided for @reviewTagClean.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get reviewTagClean;

  /// No description provided for @reviewTagLocation.
  ///
  /// In en, this message translates to:
  /// **'Great location'**
  String get reviewTagLocation;

  /// No description provided for @reviewTagValue.
  ///
  /// In en, this message translates to:
  /// **'Good value'**
  String get reviewTagValue;

  /// No description provided for @reviewTagStaff.
  ///
  /// In en, this message translates to:
  /// **'Friendly staff'**
  String get reviewTagStaff;

  /// No description provided for @reviewTagScenic.
  ///
  /// In en, this message translates to:
  /// **'Scenic'**
  String get reviewTagScenic;

  /// No description provided for @reviewTagFood.
  ///
  /// In en, this message translates to:
  /// **'Good food'**
  String get reviewTagFood;

  /// No description provided for @reviewTagQuiet.
  ///
  /// In en, this message translates to:
  /// **'Quiet'**
  String get reviewTagQuiet;

  /// No description provided for @reviewTagKids.
  ///
  /// In en, this message translates to:
  /// **'Family friendly'**
  String get reviewTagKids;

  /// No description provided for @expTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip expenses'**
  String get expTitle;

  /// No description provided for @expShort.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expShort;

  /// No description provided for @expAdd.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get expAdd;

  /// No description provided for @expEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit expense'**
  String get expEdit;

  /// No description provided for @expOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get expOk;

  /// No description provided for @expRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get expRetry;

  /// No description provided for @expSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get expSave;

  /// No description provided for @expDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get expDelete;

  /// No description provided for @expTabExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expTabExpenses;

  /// No description provided for @expTabBalances.
  ///
  /// In en, this message translates to:
  /// **'Settle up'**
  String get expTabBalances;

  /// No description provided for @expEmpty.
  ///
  /// In en, this message translates to:
  /// **'No expenses yet. Add the first one.'**
  String get expEmpty;

  /// No description provided for @expHoldToDelete.
  ///
  /// In en, this message translates to:
  /// **'Tap to edit, hold to delete'**
  String get expHoldToDelete;

  /// No description provided for @expEditOnWeb.
  ///
  /// In en, this message translates to:
  /// **'This split has details that can only be edited on the website.'**
  String get expEditOnWeb;

  /// No description provided for @expWhoPaysWhom.
  ///
  /// In en, this message translates to:
  /// **'Who pays whom'**
  String get expWhoPaysWhom;

  /// No description provided for @expAllSettled.
  ///
  /// In en, this message translates to:
  /// **'Everyone is settled up.'**
  String get expAllSettled;

  /// No description provided for @expMarkPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark as paid'**
  String get expMarkPaid;

  /// No description provided for @expRecordTitle.
  ///
  /// In en, this message translates to:
  /// **'Record this payment?'**
  String get expRecordTitle;

  /// No description provided for @expPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get expPayments;

  /// No description provided for @expPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for confirmation'**
  String get expPending;

  /// No description provided for @expConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get expConfirmed;

  /// No description provided for @expRejected.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get expRejected;

  /// No description provided for @expCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get expCancelled;

  /// No description provided for @expConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm received'**
  String get expConfirm;

  /// No description provided for @expReject.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get expReject;

  /// No description provided for @expPeople.
  ///
  /// In en, this message translates to:
  /// **'People sharing costs'**
  String get expPeople;

  /// No description provided for @expCompanion.
  ///
  /// In en, this message translates to:
  /// **'No TripSense account'**
  String get expCompanion;

  /// No description provided for @expAddCompanion.
  ///
  /// In en, this message translates to:
  /// **'Add a companion'**
  String get expAddCompanion;

  /// No description provided for @expCompanionHint.
  ///
  /// In en, this message translates to:
  /// **'Their name'**
  String get expCompanionHint;

  /// No description provided for @expFinalize.
  ///
  /// In en, this message translates to:
  /// **'Close the books'**
  String get expFinalize;

  /// No description provided for @expFinalizeBody.
  ///
  /// In en, this message translates to:
  /// **'Expenses are locked until you reopen them.'**
  String get expFinalizeBody;

  /// No description provided for @expReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen expenses'**
  String get expReopen;

  /// No description provided for @expReopenHint.
  ///
  /// In en, this message translates to:
  /// **'Why are you reopening?'**
  String get expReopenHint;

  /// No description provided for @expFinalizedNote.
  ///
  /// In en, this message translates to:
  /// **'Expenses are closed.'**
  String get expFinalizedNote;

  /// No description provided for @expTotal.
  ///
  /// In en, this message translates to:
  /// **'Group spending'**
  String get expTotal;

  /// No description provided for @expYouAreEven.
  ///
  /// In en, this message translates to:
  /// **'You are settled up'**
  String get expYouAreEven;

  /// No description provided for @expFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'What was it for?'**
  String get expFieldTitle;

  /// No description provided for @expFieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get expFieldAmount;

  /// No description provided for @expFieldCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get expFieldCategory;

  /// No description provided for @expFieldPayer.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get expFieldPayer;

  /// No description provided for @expFieldSplit.
  ///
  /// In en, this message translates to:
  /// **'Split between'**
  String get expFieldSplit;

  /// No description provided for @expSplitEven.
  ///
  /// In en, this message translates to:
  /// **'Evenly'**
  String get expSplitEven;

  /// No description provided for @expSplitExact.
  ///
  /// In en, this message translates to:
  /// **'Exact amounts'**
  String get expSplitExact;

  /// No description provided for @expNeedTitle.
  ///
  /// In en, this message translates to:
  /// **'Say what the expense was for.'**
  String get expNeedTitle;

  /// No description provided for @expNeedAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above 0.'**
  String get expNeedAmount;

  /// No description provided for @expNeedPeople.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one person.'**
  String get expNeedPeople;

  /// No description provided for @expExactMismatch.
  ///
  /// In en, this message translates to:
  /// **'The amounts must add up to the total.'**
  String get expExactMismatch;

  /// No description provided for @expCatFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get expCatFood;

  /// No description provided for @expCatLodging.
  ///
  /// In en, this message translates to:
  /// **'Lodging'**
  String get expCatLodging;

  /// No description provided for @expCatTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get expCatTransport;

  /// No description provided for @expCatTicket.
  ///
  /// In en, this message translates to:
  /// **'Tickets'**
  String get expCatTicket;

  /// No description provided for @expCatShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get expCatShopping;

  /// No description provided for @expCatOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get expCatOther;

  /// No description provided for @expPaidBy.
  ///
  /// In en, this message translates to:
  /// **'Paid by {name}'**
  String expPaidBy(String name);

  /// No description provided for @expDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String expDeleteTitle(String name);

  /// No description provided for @expYouGetBack.
  ///
  /// In en, this message translates to:
  /// **'You get back {amount}'**
  String expYouGetBack(String amount);

  /// No description provided for @expYouOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe {amount}'**
  String expYouOwe(String amount);

  /// No description provided for @expOverBudget.
  ///
  /// In en, this message translates to:
  /// **'Over budget by {amount}'**
  String expOverBudget(String amount);

  /// No description provided for @expBudgetLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left in the budget'**
  String expBudgetLeft(String amount);

  /// No description provided for @authOr.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get authOr;

  /// No description provided for @authContinueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueWithGoogle;

  /// No description provided for @authContinueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get authContinueWithApple;

  /// No description provided for @authNoAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get authNoAccount;

  /// No description provided for @authRegisterTitle.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authRegisterTitle;

  /// No description provided for @authRegisterButton.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authRegisterButton;

  /// No description provided for @authRegisterPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Create a password'**
  String get authRegisterPasswordTitle;

  /// No description provided for @authHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get authHaveAccount;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// No description provided for @authForgotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we\'ll send you a 6-digit code.'**
  String get authForgotSubtitle;

  /// No description provided for @authSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get authSendCode;

  /// No description provided for @authResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get authResetTitle;

  /// No description provided for @authNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get authNewPassword;

  /// No description provided for @authResetButton.
  ///
  /// In en, this message translates to:
  /// **'Update password'**
  String get authResetButton;

  /// No description provided for @errResetCode.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired.'**
  String get errResetCode;

  /// No description provided for @authForgotUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This email is not registered, or the account signs in with Google.'**
  String get authForgotUnavailable;

  /// No description provided for @exploreHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Where to today?'**
  String get exploreHeroTitle;

  /// No description provided for @exploreHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find places, food and stays for your next trip.'**
  String get exploreHeroSubtitle;

  /// No description provided for @exploreSuggestedTitle.
  ///
  /// In en, this message translates to:
  /// **'Picked for you'**
  String get exploreSuggestedTitle;

  /// No description provided for @exploreAskAi.
  ///
  /// In en, this message translates to:
  /// **'Ask AI'**
  String get exploreAskAi;

  /// No description provided for @reviewReadMore.
  ///
  /// In en, this message translates to:
  /// **'See more'**
  String get reviewReadMore;

  /// No description provided for @authReenterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the code again'**
  String get authReenterCode;

  /// No description provided for @authResetDone.
  ///
  /// In en, this message translates to:
  /// **'Password updated. Please sign in.'**
  String get authResetDone;

  /// No description provided for @authVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get authVerifyTitle;

  /// No description provided for @authVerifySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code sent to {email}.'**
  String authVerifySubtitle(String email);

  /// No description provided for @authOtpCode.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get authOtpCode;

  /// No description provided for @authVerifyButton.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get authVerifyButton;

  /// No description provided for @authResendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get authResendCode;

  /// No description provided for @authCodeSent.
  ///
  /// In en, this message translates to:
  /// **'A new code has been sent.'**
  String get authCodeSent;

  /// No description provided for @authVerified.
  ///
  /// In en, this message translates to:
  /// **'Email verified. Please sign in.'**
  String get authVerified;

  /// No description provided for @validationEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get validationEmail;

  /// No description provided for @validationPasswordMin.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least {min} characters'**
  String validationPasswordMin(int min);

  /// No description provided for @validationOtp.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get validationOtp;

  /// No description provided for @onbEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Make TripSense yours'**
  String get onbEyebrow;

  /// No description provided for @onbProgress.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onbProgress(int current, int total);

  /// No description provided for @onbSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get onbSkip;

  /// No description provided for @onbFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get onbFinish;

  /// No description provided for @onbSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get onbSaving;

  /// No description provided for @onbLoadRetry.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your setup. Try again.'**
  String get onbLoadRetry;

  /// No description provided for @onbNameTitle.
  ///
  /// In en, this message translates to:
  /// **'What should we call you?'**
  String get onbNameTitle;

  /// No description provided for @onbNameHint.
  ///
  /// In en, this message translates to:
  /// **'Your display name'**
  String get onbNameHint;

  /// No description provided for @onbHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Where are you currently based?'**
  String get onbHomeTitle;

  /// No description provided for @onbHomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This helps us tailor itineraries and departure points for you.'**
  String get onbHomeSubtitle;

  /// No description provided for @onbHomeHint.
  ///
  /// In en, this message translates to:
  /// **'Search or pick your home city…'**
  String get onbHomeHint;

  /// No description provided for @onbVisitedTitle.
  ///
  /// In en, this message translates to:
  /// **'Where have you traveled?'**
  String get onbVisitedTitle;

  /// No description provided for @onbVisitedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select places you have visited so AI can suggest fresh experiences.'**
  String get onbVisitedSubtitle;

  /// No description provided for @onbBucketTitle.
  ///
  /// In en, this message translates to:
  /// **'Where is on your bucket list?'**
  String get onbBucketTitle;

  /// No description provided for @onbBucketSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Destinations you dream of visiting. We will tailor recommendations around them.'**
  String get onbBucketSubtitle;

  /// No description provided for @onbPlacesHint.
  ///
  /// In en, this message translates to:
  /// **'Search or type another destination…'**
  String get onbPlacesHint;

  /// No description provided for @onbPlacesAdd.
  ///
  /// In en, this message translates to:
  /// **'Add \"{name}\"'**
  String onbPlacesAdd(String name);

  /// No description provided for @onbPlacesMax.
  ///
  /// In en, this message translates to:
  /// **'Maximum 20 destinations per list.'**
  String get onbPlacesMax;

  /// No description provided for @onbPlacesSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String onbPlacesSelected(int count);

  /// No description provided for @onbPartyTitle.
  ///
  /// In en, this message translates to:
  /// **'Who do you usually travel with?'**
  String get onbPartyTitle;

  /// No description provided for @onbPartySubtitle.
  ///
  /// In en, this message translates to:
  /// **'This helps tailor suggestions to your travel rhythm.'**
  String get onbPartySubtitle;

  /// No description provided for @onbBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'How much do you plan to spend per person each day?'**
  String get onbBudgetTitle;

  /// No description provided for @onbBudgetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your daily budget per person in VND, then choose a spending level.'**
  String get onbBudgetSubtitle;

  /// No description provided for @onbBudgetLabel.
  ///
  /// In en, this message translates to:
  /// **'Budget (VND/person/day)'**
  String get onbBudgetLabel;

  /// No description provided for @onbBudgetHint.
  ///
  /// In en, this message translates to:
  /// **'E.g. 700.000'**
  String get onbBudgetHint;

  /// No description provided for @onbBudgetInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole amount from 1 to 1,000,000,000 VND.'**
  String get onbBudgetInvalid;

  /// No description provided for @onbStayTitle.
  ///
  /// In en, this message translates to:
  /// **'Where do you like to stay?'**
  String get onbStayTitle;

  /// No description provided for @onbStaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick one or more stays that feel right for you.'**
  String get onbStaySubtitle;

  /// No description provided for @onbFoodTitle.
  ///
  /// In en, this message translates to:
  /// **'How do you like to eat when travelling?'**
  String get onbFoodTitle;

  /// No description provided for @onbFoodSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick the food experiences you would like to discover.'**
  String get onbFoodSubtitle;

  /// No description provided for @onbActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'What do you enjoy doing?'**
  String get onbActivityTitle;

  /// No description provided for @onbActivitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the experiences that make a weekend memorable.'**
  String get onbActivitySubtitle;

  /// No description provided for @onbCustomAddOther.
  ///
  /// In en, this message translates to:
  /// **'Add other choice'**
  String get onbCustomAddOther;

  /// No description provided for @onbCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your choice…'**
  String get onbCustomHint;

  /// No description provided for @onbCustomAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get onbCustomAdd;

  /// No description provided for @onbCustomRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove choice'**
  String get onbCustomRemove;

  /// No description provided for @onbNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Anything else TripSense should know about you?'**
  String get onbNoteTitle;

  /// No description provided for @onbNoteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share any dietary needs, unique habits or style notes so AI can personalize your trips.'**
  String get onbNoteSubtitle;

  /// No description provided for @onbNoteHint.
  ///
  /// In en, this message translates to:
  /// **'E.g. I prefer slow travel, film photography, quiet cafés…'**
  String get onbNoteHint;

  /// No description provided for @onbNoteCount.
  ///
  /// In en, this message translates to:
  /// **'{current} / {max} characters'**
  String onbNoteCount(int current, int max);

  /// No description provided for @onbTagPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photography & sightseeing'**
  String get onbTagPhoto;

  /// No description provided for @onbTagCafe.
  ///
  /// In en, this message translates to:
  /// **'Aesthetic & cozy cafés'**
  String get onbTagCafe;

  /// No description provided for @onbTagNature.
  ///
  /// In en, this message translates to:
  /// **'Immersed in nature'**
  String get onbTagNature;

  /// No description provided for @onbTagBeach.
  ///
  /// In en, this message translates to:
  /// **'Scenic beach walks'**
  String get onbTagBeach;

  /// No description provided for @onbTagTrek.
  ///
  /// In en, this message translates to:
  /// **'Adventure trekking'**
  String get onbTagTrek;

  /// No description provided for @onbTagVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian friendly'**
  String get onbTagVegetarian;

  /// No description provided for @onbValidationFailed.
  ///
  /// In en, this message translates to:
  /// **'The onboarding data is incomplete or invalid. Please check your budget and earlier steps.'**
  String get onbValidationFailed;

  /// No description provided for @optSolo.
  ///
  /// In en, this message translates to:
  /// **'Solo'**
  String get optSolo;

  /// No description provided for @optCouple.
  ///
  /// In en, this message translates to:
  /// **'As a couple'**
  String get optCouple;

  /// No description provided for @optFriends.
  ///
  /// In en, this message translates to:
  /// **'With friends'**
  String get optFriends;

  /// No description provided for @optFamily.
  ///
  /// In en, this message translates to:
  /// **'With family'**
  String get optFamily;

  /// No description provided for @optBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget-friendly'**
  String get optBudget;

  /// No description provided for @optMidRange.
  ///
  /// In en, this message translates to:
  /// **'Mid-range'**
  String get optMidRange;

  /// No description provided for @optPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get optPremium;

  /// No description provided for @optHotel.
  ///
  /// In en, this message translates to:
  /// **'Hotel'**
  String get optHotel;

  /// No description provided for @optHomestay.
  ///
  /// In en, this message translates to:
  /// **'Homestay'**
  String get optHomestay;

  /// No description provided for @optResort.
  ///
  /// In en, this message translates to:
  /// **'Resort'**
  String get optResort;

  /// No description provided for @optHostel.
  ///
  /// In en, this message translates to:
  /// **'Hostel'**
  String get optHostel;

  /// No description provided for @optLocalFood.
  ///
  /// In en, this message translates to:
  /// **'Local food'**
  String get optLocalFood;

  /// No description provided for @optStreetFood.
  ///
  /// In en, this message translates to:
  /// **'Street food'**
  String get optStreetFood;

  /// No description provided for @optFineDining.
  ///
  /// In en, this message translates to:
  /// **'Fine dining'**
  String get optFineDining;

  /// No description provided for @optCafe.
  ///
  /// In en, this message translates to:
  /// **'Aesthetic cafés'**
  String get optCafe;

  /// No description provided for @optNature.
  ///
  /// In en, this message translates to:
  /// **'Nature & Wildlife'**
  String get optNature;

  /// No description provided for @optHiking.
  ///
  /// In en, this message translates to:
  /// **'Hiking & Trekking'**
  String get optHiking;

  /// No description provided for @optCulture.
  ///
  /// In en, this message translates to:
  /// **'Culture & History'**
  String get optCulture;

  /// No description provided for @optBeach.
  ///
  /// In en, this message translates to:
  /// **'Scenic beach walks'**
  String get optBeach;

  /// No description provided for @optNightlife.
  ///
  /// In en, this message translates to:
  /// **'Nightlife'**
  String get optNightlife;

  /// No description provided for @navChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get navChat;

  /// No description provided for @navSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get navSaved;

  /// No description provided for @onbProgressPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String onbProgressPercent(int percent);

  /// No description provided for @exploreSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search places, food, cafés…'**
  String get exploreSearchHint;

  /// No description provided for @exploreClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get exploreClearSearch;

  /// No description provided for @exploreTabForYou.
  ///
  /// In en, this message translates to:
  /// **'For you'**
  String get exploreTabForYou;

  /// No description provided for @exploreTabFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get exploreTabFood;

  /// No description provided for @exploreTabCafes.
  ///
  /// In en, this message translates to:
  /// **'Cafés'**
  String get exploreTabCafes;

  /// No description provided for @explorePlacesIn.
  ///
  /// In en, this message translates to:
  /// **'Places in {city}'**
  String explorePlacesIn(String city);

  /// No description provided for @explorePlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan a trip to {city}'**
  String explorePlanTitle(String city);

  /// No description provided for @explorePlanBody.
  ///
  /// In en, this message translates to:
  /// **'Give the days and budget; TripSense lays out each day.'**
  String get explorePlanBody;

  /// No description provided for @exploreTabStays.
  ///
  /// In en, this message translates to:
  /// **'Stays'**
  String get exploreTabStays;

  /// No description provided for @exploreTabAttractions.
  ///
  /// In en, this message translates to:
  /// **'Attractions'**
  String get exploreTabAttractions;

  /// No description provided for @exploreEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No places found'**
  String get exploreEmptyTitle;

  /// No description provided for @exploreEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Try another keyword or destination.'**
  String get exploreEmptyHint;

  /// No description provided for @exploreSearchResults.
  ///
  /// In en, this message translates to:
  /// **'Results for \"{query}\"'**
  String exploreSearchResults(String query);

  /// No description provided for @exploreFallbackNote.
  ///
  /// In en, this message translates to:
  /// **'Showing popular places while we personalize your feed.'**
  String get exploreFallbackNote;

  /// No description provided for @exploreChooseDestination.
  ///
  /// In en, this message translates to:
  /// **'Choose destination'**
  String get exploreChooseDestination;

  /// No description provided for @placeReviewsCount.
  ///
  /// In en, this message translates to:
  /// **'({count})'**
  String placeReviewsCount(int count);

  /// No description provided for @placeOpenToday.
  ///
  /// In en, this message translates to:
  /// **'Today: {hours}'**
  String placeOpenToday(String hours);

  /// No description provided for @placeAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get placeAbout;

  /// No description provided for @placeHours.
  ///
  /// In en, this message translates to:
  /// **'Opening hours'**
  String get placeHours;

  /// No description provided for @placeContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get placeContact;

  /// No description provided for @placeReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews from other sources'**
  String get placeReviews;

  /// No description provided for @placeAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get placeAddress;

  /// No description provided for @placeNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'No photo yet'**
  String get placeNoPhoto;

  /// No description provided for @placeBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get placeBack;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get commonCreate;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @savedTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved places'**
  String get savedTitle;

  /// No description provided for @savedDescription.
  ///
  /// In en, this message translates to:
  /// **'All the places you saved for later.'**
  String get savedDescription;

  /// No description provided for @savedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved places yet'**
  String get savedEmptyTitle;

  /// No description provided for @savedEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Save places from Explore to find them here.'**
  String get savedEmptyHint;

  /// No description provided for @savedAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get savedAll;

  /// No description provided for @savedManageCollections.
  ///
  /// In en, this message translates to:
  /// **'Manage collections'**
  String get savedManageCollections;

  /// No description provided for @savedLoadMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load more places.'**
  String get savedLoadMoreFailed;

  /// No description provided for @saveButtonSave.
  ///
  /// In en, this message translates to:
  /// **'Save place'**
  String get saveButtonSave;

  /// No description provided for @saveButtonSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. Edit collections'**
  String get saveButtonSaved;

  /// No description provided for @saveToCollection.
  ///
  /// In en, this message translates to:
  /// **'Save to collection'**
  String get saveToCollection;

  /// No description provided for @collectionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get collectionsTitle;

  /// No description provided for @collectionsDescription.
  ///
  /// In en, this message translates to:
  /// **'Organize saved places into collections.'**
  String get collectionsDescription;

  /// No description provided for @collectionCreate.
  ///
  /// In en, this message translates to:
  /// **'Create collection'**
  String get collectionCreate;

  /// No description provided for @collectionRename.
  ///
  /// In en, this message translates to:
  /// **'Rename collection'**
  String get collectionRename;

  /// No description provided for @collectionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete collection'**
  String get collectionDelete;

  /// No description provided for @collectionDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'The collection will be deleted. Saved places remain available in other collections.'**
  String get collectionDeleteHint;

  /// No description provided for @collectionNameHint.
  ///
  /// In en, this message translates to:
  /// **'New collection name'**
  String get collectionNameHint;

  /// No description provided for @savedExploreAction.
  ///
  /// In en, this message translates to:
  /// **'Explore places'**
  String get savedExploreAction;

  /// No description provided for @savedCollectionEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No places in this collection yet'**
  String get savedCollectionEmptyTitle;

  /// No description provided for @savedCollectionEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a place, then pick this collection.'**
  String get savedCollectionEmptyHint;

  /// No description provided for @collectionNameExample.
  ///
  /// In en, this message translates to:
  /// **'For example: Da Lat coffee shops'**
  String get collectionNameExample;

  /// No description provided for @collectionsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No collections yet'**
  String get collectionsEmptyTitle;

  /// No description provided for @collectionsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Create a collection to organize places you want to remember.'**
  String get collectionsEmptyHint;

  /// No description provided for @collectionPlacesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 place} other{{count} places}}'**
  String collectionPlacesCount(int count);

  /// No description provided for @exploreShowMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get exploreShowMap;

  /// No description provided for @exploreShowList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get exploreShowList;

  /// No description provided for @placeLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get placeLocation;

  /// No description provided for @tripsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your trips'**
  String get tripsTitle;

  /// No description provided for @tripsDescription.
  ///
  /// In en, this message translates to:
  /// **'Plan, share and follow every journey.'**
  String get tripsDescription;

  /// No description provided for @tripsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No trips yet'**
  String get tripsEmptyTitle;

  /// No description provided for @tripsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Create your first trip to start planning.'**
  String get tripsEmptyHint;

  /// No description provided for @tripsLoadMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load more trips.'**
  String get tripsLoadMoreFailed;

  /// No description provided for @tripCreate.
  ///
  /// In en, this message translates to:
  /// **'Plan a trip'**
  String get tripCreate;

  /// No description provided for @tripCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New trip'**
  String get tripCreateTitle;

  /// No description provided for @tripCreateSubmit.
  ///
  /// In en, this message translates to:
  /// **'Create trip'**
  String get tripCreateSubmit;

  /// No description provided for @tripFieldName.
  ///
  /// In en, this message translates to:
  /// **'Trip name'**
  String get tripFieldName;

  /// No description provided for @tripFieldDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get tripFieldDestination;

  /// No description provided for @tripFieldStart.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get tripFieldStart;

  /// No description provided for @tripFieldEnd.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get tripFieldEnd;

  /// No description provided for @tripFieldTravelers.
  ///
  /// In en, this message translates to:
  /// **'Travelers'**
  String get tripFieldTravelers;

  /// No description provided for @tripFieldBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget (VND)'**
  String get tripFieldBudget;

  /// No description provided for @tripFieldNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get tripFieldNotes;

  /// No description provided for @tripPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get tripPickDate;

  /// No description provided for @tripDatesInvalid.
  ///
  /// In en, this message translates to:
  /// **'The end date must be on or after the start date.'**
  String get tripDatesInvalid;

  /// No description provided for @tripNumberInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number.'**
  String get tripNumberInvalid;

  /// No description provided for @tripDaysCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String tripDaysCount(int count);

  /// No description provided for @tripStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get tripStatusDraft;

  /// No description provided for @tripStatusUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get tripStatusUpcoming;

  /// No description provided for @tripStatusOngoing.
  ///
  /// In en, this message translates to:
  /// **'Ongoing'**
  String get tripStatusOngoing;

  /// No description provided for @tripStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tripStatusCompleted;

  /// No description provided for @tripStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get tripStatusCancelled;

  /// No description provided for @tripStatusArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get tripStatusArchived;

  /// No description provided for @tripItinerary.
  ///
  /// In en, this message translates to:
  /// **'Itinerary'**
  String get tripItinerary;

  /// No description provided for @tripDayLabel.
  ///
  /// In en, this message translates to:
  /// **'Day {number}'**
  String tripDayLabel(int number);

  /// No description provided for @tripDayEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for this day.'**
  String get tripDayEmpty;

  /// No description provided for @tripAddStop.
  ///
  /// In en, this message translates to:
  /// **'Add stop'**
  String get tripAddStop;

  /// No description provided for @tripAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add to this day'**
  String get tripAddItem;

  /// No description provided for @tripItemTitle.
  ///
  /// In en, this message translates to:
  /// **'What are you doing?'**
  String get tripItemTitle;

  /// No description provided for @tripItemStart.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get tripItemStart;

  /// No description provided for @tripItemEnd.
  ///
  /// In en, this message translates to:
  /// **'End time'**
  String get tripItemEnd;

  /// No description provided for @tripItemNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get tripItemNotes;

  /// No description provided for @tripItemTypePlace.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get tripItemTypePlace;

  /// No description provided for @tripItemTypeMeal.
  ///
  /// In en, this message translates to:
  /// **'Meal'**
  String get tripItemTypeMeal;

  /// No description provided for @tripItemTypeHotel.
  ///
  /// In en, this message translates to:
  /// **'Hotel'**
  String get tripItemTypeHotel;

  /// No description provided for @tripItemTypeFlight.
  ///
  /// In en, this message translates to:
  /// **'Flight'**
  String get tripItemTypeFlight;

  /// No description provided for @tripItemTypeTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get tripItemTypeTransfer;

  /// No description provided for @tripItemTypeActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get tripItemTypeActivity;

  /// No description provided for @tripItemTypeNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get tripItemTypeNote;

  /// No description provided for @tripItemMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get tripItemMarkDone;

  /// No description provided for @tripItemMarkPlanned.
  ///
  /// In en, this message translates to:
  /// **'Mark as planned'**
  String get tripItemMarkPlanned;

  /// No description provided for @tripItemSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get tripItemSkip;

  /// No description provided for @tripItemDelete.
  ///
  /// In en, this message translates to:
  /// **'Remove from itinerary'**
  String get tripItemDelete;

  /// No description provided for @tripItemDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'This item will be removed from the day.'**
  String get tripItemDeleteHint;

  /// No description provided for @tripReadOnly.
  ///
  /// In en, this message translates to:
  /// **'You can view this trip but not edit it.'**
  String get tripReadOnly;

  /// No description provided for @tripCancelTrip.
  ///
  /// In en, this message translates to:
  /// **'Cancel trip'**
  String get tripCancelTrip;

  /// No description provided for @tripConfirmTrip.
  ///
  /// In en, this message translates to:
  /// **'Confirm trip'**
  String get tripConfirmTrip;

  /// No description provided for @tripDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete trip'**
  String get tripDelete;

  /// No description provided for @tripDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'The trip and its itinerary will be deleted for everyone.'**
  String get tripDeleteHint;

  /// No description provided for @tripMembers.
  ///
  /// In en, this message translates to:
  /// **'Travelers & invitations'**
  String get tripMembers;

  /// No description provided for @tripInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get tripInvite;

  /// No description provided for @tripInviteEmail.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get tripInviteEmail;

  /// No description provided for @tripInviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent.'**
  String get tripInviteSent;

  /// No description provided for @tripRoleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get tripRoleOwner;

  /// No description provided for @tripRoleEditor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get tripRoleEditor;

  /// No description provided for @tripRoleViewer.
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get tripRoleViewer;

  /// No description provided for @tripMemberRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from trip'**
  String get tripMemberRemove;

  /// No description provided for @tripLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave trip'**
  String get tripLeave;

  /// No description provided for @tripLeaveHint.
  ///
  /// In en, this message translates to:
  /// **'You will lose access to this trip.'**
  String get tripLeaveHint;

  /// No description provided for @tripPendingInvites.
  ///
  /// In en, this message translates to:
  /// **'Pending invitations'**
  String get tripPendingInvites;

  /// No description provided for @tripInvitationsBanner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 trip invitation} other{{count} trip invitations}}'**
  String tripInvitationsBanner(int count);

  /// No description provided for @tripInvitationFrom.
  ///
  /// In en, this message translates to:
  /// **'{trip}, as {role}'**
  String tripInvitationFrom(String trip, String role);

  /// No description provided for @tripInvitationAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get tripInvitationAccept;

  /// No description provided for @tripInvitationDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get tripInvitationDecline;

  /// No description provided for @tripJoinTitle.
  ///
  /// In en, this message translates to:
  /// **'Join a trip'**
  String get tripJoinTitle;

  /// No description provided for @tripJoinInvalid.
  ///
  /// In en, this message translates to:
  /// **'This invitation link is invalid or has expired.'**
  String get tripJoinInvalid;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @profileEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profileEdit;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get profileName;

  /// No description provided for @profileBio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get profileBio;

  /// No description provided for @profileLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get profileLocation;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved'**
  String get profileSaved;

  /// No description provided for @profileEmptyBio.
  ///
  /// In en, this message translates to:
  /// **'Add a short bio so other travelers can get to know you.'**
  String get profileEmptyBio;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageVi.
  ///
  /// In en, this message translates to:
  /// **'Tiếng Việt'**
  String get settingsLanguageVi;

  /// No description provided for @settingsLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEn;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @settingsChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get settingsChangePassword;

  /// No description provided for @settingsCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get settingsCurrentPassword;

  /// No description provided for @settingsNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get settingsNewPassword;

  /// No description provided for @settingsPasswordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password updated'**
  String get settingsPasswordChanged;

  /// No description provided for @settingsPasswordWrong.
  ///
  /// In en, this message translates to:
  /// **'Current password is incorrect'**
  String get settingsPasswordWrong;

  /// No description provided for @settingsNoPassword.
  ///
  /// In en, this message translates to:
  /// **'This account has no password yet. Use “Forgot password” on the login screen to set one.'**
  String get settingsNoPassword;

  /// No description provided for @tripReorderHint.
  ///
  /// In en, this message translates to:
  /// **'Hold and drag to reorder'**
  String get tripReorderHint;

  /// No description provided for @tripReorderConflict.
  ///
  /// In en, this message translates to:
  /// **'This day was changed elsewhere. The latest order has been loaded.'**
  String get tripReorderConflict;

  /// No description provided for @placeAddToTrip.
  ///
  /// In en, this message translates to:
  /// **'Add to trip'**
  String get placeAddToTrip;

  /// No description provided for @placeChooseTrip.
  ///
  /// In en, this message translates to:
  /// **'Choose a trip'**
  String get placeChooseTrip;

  /// No description provided for @placeNewTrip.
  ///
  /// In en, this message translates to:
  /// **'Create a new trip'**
  String get placeNewTrip;

  /// No description provided for @placeNoTrips.
  ///
  /// In en, this message translates to:
  /// **'You have no trips yet.'**
  String get placeNoTrips;

  /// No description provided for @placeInTrip.
  ///
  /// In en, this message translates to:
  /// **'Already in this trip'**
  String get placeInTrip;

  /// No description provided for @placeAddedToTrip.
  ///
  /// In en, this message translates to:
  /// **'Added to {trip}'**
  String placeAddedToTrip(String trip);

  /// No description provided for @placeRemovedFromTrip.
  ///
  /// In en, this message translates to:
  /// **'Removed from {trip}'**
  String placeRemovedFromTrip(String trip);

  /// No description provided for @placeGallery.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get placeGallery;

  /// No description provided for @placeClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get placeClose;

  /// No description provided for @placeDirections.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get placeDirections;

  /// No description provided for @placeDirectionsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the maps app.'**
  String get placeDirectionsFailed;

  /// No description provided for @placeDistanceAway.
  ///
  /// In en, this message translates to:
  /// **'{distance} away'**
  String placeDistanceAway(String distance);

  /// No description provided for @placeLocationOff.
  ///
  /// In en, this message translates to:
  /// **'Turn on location to see distances.'**
  String get placeLocationOff;

  /// No description provided for @exploreLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get exploreLoadMore;

  /// No description provided for @savedSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search saved places'**
  String get savedSearchHint;

  /// No description provided for @savedSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved place matches your search.'**
  String get savedSearchEmpty;

  /// No description provided for @profileChangeAvatar.
  ///
  /// In en, this message translates to:
  /// **'Change avatar'**
  String get profileChangeAvatar;

  /// No description provided for @profileChangeCover.
  ///
  /// In en, this message translates to:
  /// **'Change cover'**
  String get profileChangeCover;

  /// No description provided for @profileUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not upload the image. Please try again.'**
  String get profileUploadFailed;

  /// No description provided for @profileSocialLinks.
  ///
  /// In en, this message translates to:
  /// **'Social links'**
  String get profileSocialLinks;

  /// No description provided for @profileFacebook.
  ///
  /// In en, this message translates to:
  /// **'Facebook link'**
  String get profileFacebook;

  /// No description provided for @profileInstagram.
  ///
  /// In en, this message translates to:
  /// **'Instagram link'**
  String get profileInstagram;

  /// No description provided for @profileSocialInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid https link.'**
  String get profileSocialInvalid;

  /// No description provided for @settingsLogoutAll.
  ///
  /// In en, this message translates to:
  /// **'Sign out of all devices'**
  String get settingsLogoutAll;

  /// No description provided for @settingsLogoutAllHint.
  ///
  /// In en, this message translates to:
  /// **'You will be signed out everywhere, including this device.'**
  String get settingsLogoutAllHint;

  /// No description provided for @settingsSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & support'**
  String get settingsSupport;

  /// No description provided for @supportTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & support'**
  String get supportTitle;

  /// No description provided for @supportFaqTitle.
  ///
  /// In en, this message translates to:
  /// **'Frequently asked questions'**
  String get supportFaqTitle;

  /// No description provided for @supportFaq1Q.
  ///
  /// In en, this message translates to:
  /// **'How do I plan a trip?'**
  String get supportFaq1Q;

  /// No description provided for @supportFaq1A.
  ///
  /// In en, this message translates to:
  /// **'Open the Trips tab, tap \"Create trip\", pick a destination and dates, then add places to each day.'**
  String get supportFaq1A;

  /// No description provided for @supportFaq2Q.
  ///
  /// In en, this message translates to:
  /// **'How do I invite friends?'**
  String get supportFaq2Q;

  /// No description provided for @supportFaq2A.
  ///
  /// In en, this message translates to:
  /// **'Open a trip, tap Members and send an invitation by email. You choose whether they can edit or only view.'**
  String get supportFaq2A;

  /// No description provided for @supportFaq3Q.
  ///
  /// In en, this message translates to:
  /// **'Why can’t I see distances?'**
  String get supportFaq3Q;

  /// No description provided for @supportFaq3A.
  ///
  /// In en, this message translates to:
  /// **'Distances need location permission. Enable it in your phone settings and reopen the place.'**
  String get supportFaq3A;

  /// No description provided for @supportContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get supportContactTitle;

  /// No description provided for @supportContactBody.
  ///
  /// In en, this message translates to:
  /// **'Email support@tripsense.vn and we will reply within one business day.'**
  String get supportContactBody;

  /// No description provided for @calendarUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get calendarUpcoming;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarTitle;

  /// No description provided for @calendarToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calendarToday;

  /// No description provided for @calendarPrevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get calendarPrevMonth;

  /// No description provided for @calendarNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get calendarNextMonth;

  /// No description provided for @calendarTripsOnDay.
  ///
  /// In en, this message translates to:
  /// **'Trips on this day'**
  String get calendarTripsOnDay;

  /// No description provided for @calendarPlansOnDay.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get calendarPlansOnDay;

  /// No description provided for @calendarNothingToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for this day.'**
  String get calendarNothingToday;

  /// No description provided for @calendarOpenCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarOpenCalendar;

  /// No description provided for @calendarAllDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get calendarAllDay;

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get chatTitle;

  /// No description provided for @chatDescription.
  ///
  /// In en, this message translates to:
  /// **'Talk to other travelers about trips and plans.'**
  String get chatDescription;

  /// No description provided for @chatNew.
  ///
  /// In en, this message translates to:
  /// **'New message'**
  String get chatNew;

  /// No description provided for @chatEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet'**
  String get chatEmptyTitle;

  /// No description provided for @chatEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Start one with the button above.'**
  String get chatEmptyHint;

  /// No description provided for @chatRequests.
  ///
  /// In en, this message translates to:
  /// **'Message requests'**
  String get chatRequests;

  /// No description provided for @chatRequestFrom.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to message you'**
  String chatRequestFrom(String name);

  /// No description provided for @chatAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get chatAccept;

  /// No description provided for @chatDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get chatDecline;

  /// No description provided for @chatWaitingFor.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name} to accept your message.'**
  String chatWaitingFor(String name);

  /// No description provided for @chatDeclinedNotice.
  ///
  /// In en, this message translates to:
  /// **'This conversation was declined.'**
  String get chatDeclinedNotice;

  /// No description provided for @chatComposerHint.
  ///
  /// In en, this message translates to:
  /// **'Write a message'**
  String get chatComposerHint;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @chatSending.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get chatSending;

  /// No description provided for @chatFailed.
  ///
  /// In en, this message translates to:
  /// **'Not sent. Tap to retry.'**
  String get chatFailed;

  /// No description provided for @chatRead.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get chatRead;

  /// No description provided for @chatDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get chatDelivered;

  /// No description provided for @chatOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get chatOnline;

  /// No description provided for @chatMute.
  ///
  /// In en, this message translates to:
  /// **'Mute notifications'**
  String get chatMute;

  /// No description provided for @chatUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute notifications'**
  String get chatUnmute;

  /// No description provided for @chatBlock.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get chatBlock;

  /// No description provided for @chatBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Block this person?'**
  String get chatBlockTitle;

  /// No description provided for @chatBlockBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will no longer be able to message you.'**
  String chatBlockBody(String name);

  /// No description provided for @chatReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get chatReport;

  /// No description provided for @chatReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report this conversation'**
  String get chatReportTitle;

  /// No description provided for @chatReportHint.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get chatReportHint;

  /// No description provided for @chatReportSent.
  ///
  /// In en, this message translates to:
  /// **'Report sent. Thank you.'**
  String get chatReportSent;

  /// No description provided for @chatYouPrefix.
  ///
  /// In en, this message translates to:
  /// **'You:'**
  String get chatYouPrefix;

  /// No description provided for @chatBlockedUsers.
  ///
  /// In en, this message translates to:
  /// **'Blocked people'**
  String get chatBlockedUsers;

  /// No description provided for @chatNoBlocked.
  ///
  /// In en, this message translates to:
  /// **'You have not blocked anyone.'**
  String get chatNoBlocked;

  /// No description provided for @chatUnblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get chatUnblock;

  /// No description provided for @chatSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search people by name'**
  String get chatSearchHint;

  /// No description provided for @chatSearchMin.
  ///
  /// In en, this message translates to:
  /// **'Type at least 2 characters.'**
  String get chatSearchMin;

  /// No description provided for @chatNoResults.
  ///
  /// In en, this message translates to:
  /// **'No one found.'**
  String get chatNoResults;

  /// No description provided for @chatSharedTrip.
  ///
  /// In en, this message translates to:
  /// **'Shared a trip'**
  String get chatSharedTrip;

  /// No description provided for @chatTripUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This trip is no longer available.'**
  String get chatTripUnavailable;

  /// No description provided for @chatOffer.
  ///
  /// In en, this message translates to:
  /// **'Reservation offer'**
  String get chatOffer;

  /// No description provided for @chatYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get chatYesterday;

  /// No description provided for @chatMessageDeleted.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get chatMessageDeleted;

  /// No description provided for @chatPermissionHint.
  ///
  /// In en, this message translates to:
  /// **'Messages stay private between you and the other person.'**
  String get chatPermissionHint;

  /// No description provided for @chatMenu.
  ///
  /// In en, this message translates to:
  /// **'Conversation options'**
  String get chatMenu;

  /// No description provided for @chatOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the conversation. Try again.'**
  String get chatOpenFailed;

  /// No description provided for @chatActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get chatActionFailed;

  /// No description provided for @notifTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifTitle;

  /// No description provided for @notifBell.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifBell;

  /// No description provided for @notifAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notifAll;

  /// No description provided for @notifFilterTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get notifFilterTrips;

  /// No description provided for @notifFilterHotels.
  ///
  /// In en, this message translates to:
  /// **'Hotels'**
  String get notifFilterHotels;

  /// No description provided for @notifFilterChat.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get notifFilterChat;

  /// No description provided for @notifEmpty.
  ///
  /// In en, this message translates to:
  /// **'You are all caught up.'**
  String get notifEmpty;

  /// No description provided for @notifMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get notifMarkAllRead;

  /// No description provided for @notifTripInvitationTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip invitation'**
  String get notifTripInvitationTitle;

  /// No description provided for @notifTripInvitationBody.
  ///
  /// In en, this message translates to:
  /// **'{inviter} invited you to collaborate on \"{trip}\".'**
  String notifTripInvitationBody(String inviter, String trip);

  /// No description provided for @notifSomeone.
  ///
  /// In en, this message translates to:
  /// **'A member'**
  String get notifSomeone;

  /// No description provided for @notifNewTrip.
  ///
  /// In en, this message translates to:
  /// **'a new trip'**
  String get notifNewTrip;

  /// No description provided for @notifInvitationAccepted.
  ///
  /// In en, this message translates to:
  /// **'You joined the trip.'**
  String get notifInvitationAccepted;

  /// No description provided for @notifInvitationDeclined.
  ///
  /// In en, this message translates to:
  /// **'Invitation declined.'**
  String get notifInvitationDeclined;

  /// No description provided for @notifChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Unread messages'**
  String get notifChatTitle;

  /// No description provided for @notifChatBody.
  ///
  /// In en, this message translates to:
  /// **'{conversations, plural, =1{1 conversation} other{{conversations} conversations}} with {messages, plural, =1{1 unread message} other{{messages} unread messages}}.'**
  String notifChatBody(int conversations, int messages);

  /// No description provided for @notifHotelDefault.
  ///
  /// In en, this message translates to:
  /// **'Hotel booking update'**
  String get notifHotelDefault;

  /// No description provided for @notifHotelConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Booking confirmed'**
  String get notifHotelConfirmed;

  /// No description provided for @notifHotelCancelled.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled'**
  String get notifHotelCancelled;

  /// No description provided for @notifHotelExpired.
  ///
  /// In en, this message translates to:
  /// **'Room hold expired'**
  String get notifHotelExpired;

  /// No description provided for @notifHotelCheckedIn.
  ///
  /// In en, this message translates to:
  /// **'Checked in'**
  String get notifHotelCheckedIn;

  /// No description provided for @notifHotelCheckedOut.
  ///
  /// In en, this message translates to:
  /// **'Checked out'**
  String get notifHotelCheckedOut;

  /// No description provided for @notifHotelDetails.
  ///
  /// In en, this message translates to:
  /// **'Check your bookings for details.'**
  String get notifHotelDetails;

  /// No description provided for @notifOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update this notification. Try again.'**
  String get notifOpenFailed;

  /// No description provided for @plannerWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Where to next?'**
  String get plannerWelcomeTitle;

  /// No description provided for @plannerWelcomeHint.
  ///
  /// In en, this message translates to:
  /// **'Tell me where, when and your budget. I will draft a day-by-day plan you can save as a trip.'**
  String get plannerWelcomeHint;

  /// No description provided for @plannerSuggestion1.
  ///
  /// In en, this message translates to:
  /// **'3 days in Da Nang for two, mid budget'**
  String get plannerSuggestion1;

  /// No description provided for @plannerSuggestion2.
  ///
  /// In en, this message translates to:
  /// **'Weekend food trip in Hanoi'**
  String get plannerSuggestion2;

  /// No description provided for @plannerSuggestion3.
  ///
  /// In en, this message translates to:
  /// **'Family week in Phu Quoc'**
  String get plannerSuggestion3;

  /// No description provided for @plannerInputHint.
  ///
  /// In en, this message translates to:
  /// **'Describe your trip'**
  String get plannerInputHint;

  /// No description provided for @plannerSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get plannerSend;

  /// No description provided for @plannerStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get plannerStop;

  /// No description provided for @plannerHistory.
  ///
  /// In en, this message translates to:
  /// **'Past plans'**
  String get plannerHistory;

  /// No description provided for @plannerNewChat.
  ///
  /// In en, this message translates to:
  /// **'New plan'**
  String get plannerNewChat;

  /// No description provided for @plannerHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No plans yet. Ask for one and it will show up here.'**
  String get plannerHistoryEmpty;

  /// No description provided for @plannerDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this plan?'**
  String get plannerDeleteTitle;

  /// No description provided for @plannerDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The conversation is removed. Trips you already created stay.'**
  String get plannerDeleteBody;

  /// No description provided for @plannerDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get plannerDelete;

  /// No description provided for @plannerSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get plannerSaveChanges;

  /// No description provided for @plannerReplaceBody.
  ///
  /// In en, this message translates to:
  /// **'{days} of your trip will be replaced with this draft. Comments, reactions and costs recorded on those stops may be lost.'**
  String plannerReplaceBody(String days);

  /// No description provided for @plannerDraftNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Draft not saved to the trip yet'**
  String get plannerDraftNotSaved;

  /// No description provided for @plannerSaved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved.'**
  String get plannerSaved;

  /// No description provided for @plannerPreview.
  ///
  /// In en, this message translates to:
  /// **'View itinerary'**
  String get plannerPreview;

  /// No description provided for @plannerPreviewAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask AI to change it'**
  String get plannerPreviewAsk;

  /// No description provided for @plannerPreviewSelected.
  ///
  /// In en, this message translates to:
  /// **'{selected} of {total} stops selected'**
  String plannerPreviewSelected(int selected, int total);

  /// No description provided for @plannerThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking'**
  String get plannerThinking;

  /// No description provided for @plannerToolSearch.
  ///
  /// In en, this message translates to:
  /// **'Searching places'**
  String get plannerToolSearch;

  /// No description provided for @plannerToolBrief.
  ///
  /// In en, this message translates to:
  /// **'Noting your trip details'**
  String get plannerToolBrief;

  /// No description provided for @plannerToolProposal.
  ///
  /// In en, this message translates to:
  /// **'Drafting your itinerary'**
  String get plannerToolProposal;

  /// No description provided for @plannerToolWeather.
  ///
  /// In en, this message translates to:
  /// **'Checking the weather'**
  String get plannerToolWeather;

  /// No description provided for @plannerToolGeneric.
  ///
  /// In en, this message translates to:
  /// **'Working on it'**
  String get plannerToolGeneric;

  /// No description provided for @plannerReplyFailed.
  ///
  /// In en, this message translates to:
  /// **'The reply was interrupted.'**
  String get plannerReplyFailed;

  /// No description provided for @plannerRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get plannerRetry;

  /// No description provided for @plannerLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this conversation.'**
  String get plannerLoadFailed;

  /// No description provided for @plannerProposalMeta.
  ///
  /// In en, this message translates to:
  /// **'{days} days, {stops} stops'**
  String plannerProposalMeta(int days, int stops);

  /// No description provided for @plannerDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Day {day}: {theme}'**
  String plannerDayTitle(int day, String theme);

  /// No description provided for @plannerProposalCreate.
  ///
  /// In en, this message translates to:
  /// **'Create trip'**
  String get plannerProposalCreate;

  /// No description provided for @plannerProposalAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to trip'**
  String get plannerProposalAdd;

  /// No description provided for @plannerProposalApplied.
  ///
  /// In en, this message translates to:
  /// **'Saved to your trip'**
  String get plannerProposalApplied;

  /// No description provided for @plannerOpenTrip.
  ///
  /// In en, this message translates to:
  /// **'Open trip'**
  String get plannerOpenTrip;

  /// No description provided for @plannerPickStart.
  ///
  /// In en, this message translates to:
  /// **'Pick the first day of the trip'**
  String get plannerPickStart;

  /// No description provided for @plannerCreated.
  ///
  /// In en, this message translates to:
  /// **'Trip created.'**
  String get plannerCreated;

  /// No description provided for @plannerAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to your trip.'**
  String get plannerAdded;

  /// No description provided for @plannerLinkedTrip.
  ///
  /// In en, this message translates to:
  /// **'Linked to a trip'**
  String get plannerLinkedTrip;

  /// No description provided for @collectionDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get collectionDefaultName;

  /// No description provided for @saveQuickDone.
  ///
  /// In en, this message translates to:
  /// **'Saved to {name}'**
  String saveQuickDone(String name);

  /// No description provided for @saveQuickChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get saveQuickChange;

  /// No description provided for @tripsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plan, share and relive your journeys.'**
  String get tripsSubtitle;

  /// No description provided for @tripsNew.
  ///
  /// In en, this message translates to:
  /// **'New trip'**
  String get tripsNew;

  /// No description provided for @tripsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tripsFilterAll;

  /// No description provided for @tripsFilterOngoing.
  ///
  /// In en, this message translates to:
  /// **'Ongoing'**
  String get tripsFilterOngoing;

  /// No description provided for @tripsFilterUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get tripsFilterUpcoming;

  /// No description provided for @tripsFilterPast.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get tripsFilterPast;

  /// No description provided for @tripsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create your first trip and start adding places.'**
  String get tripsEmptyBody;

  /// No description provided for @tripsEmptyFilter.
  ///
  /// In en, this message translates to:
  /// **'No trips in this section.'**
  String get tripsEmptyFilter;

  /// No description provided for @tripsDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String tripsDays(int count);

  /// No description provided for @tripsTravelers.
  ///
  /// In en, this message translates to:
  /// **'{count} travelers'**
  String tripsTravelers(int count);

  /// No description provided for @tripFormCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New trip'**
  String get tripFormCreateTitle;

  /// No description provided for @tripFormEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit trip'**
  String get tripFormEditTitle;

  /// No description provided for @tripFormName.
  ///
  /// In en, this message translates to:
  /// **'Trip name'**
  String get tripFormName;

  /// No description provided for @tripFormDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get tripFormDestination;

  /// No description provided for @tripFormDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get tripFormDates;

  /// No description provided for @tripFormPickDates.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get tripFormPickDates;

  /// No description provided for @tripFormTravelers.
  ///
  /// In en, this message translates to:
  /// **'Travelers'**
  String get tripFormTravelers;

  /// No description provided for @tripFormBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget (VND)'**
  String get tripFormBudget;

  /// No description provided for @tripFormNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get tripFormNotes;

  /// No description provided for @tripFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save trip'**
  String get tripFormSave;

  /// No description provided for @tripFormNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a trip name.'**
  String get tripFormNameRequired;

  /// No description provided for @tripFormDestinationRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a destination.'**
  String get tripFormDestinationRequired;

  /// No description provided for @tripFormDatesRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose the trip dates.'**
  String get tripFormDatesRequired;

  /// No description provided for @tripFormTooLong.
  ///
  /// In en, this message translates to:
  /// **'A trip can last at most 30 days.'**
  String get tripFormTooLong;

  /// No description provided for @tripDetailEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit trip'**
  String get tripDetailEdit;

  /// No description provided for @tripDetailMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get tripDetailMembers;

  /// No description provided for @tripDetailBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get tripDetailBudget;

  /// No description provided for @tripDetailShare.
  ///
  /// In en, this message translates to:
  /// **'Share itinerary'**
  String get tripDetailShare;

  /// No description provided for @tripDetailShareCommunity.
  ///
  /// In en, this message translates to:
  /// **'Share to community'**
  String get tripDetailShareCommunity;

  /// No description provided for @tripDetailExport.
  ///
  /// In en, this message translates to:
  /// **'Export itinerary'**
  String get tripDetailExport;

  /// No description provided for @tripDetailDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete trip'**
  String get tripDetailDelete;

  /// No description provided for @tripDetailLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave trip'**
  String get tripDetailLeave;

  /// No description provided for @tripDetailDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this trip?'**
  String get tripDetailDeleteTitle;

  /// No description provided for @tripDetailDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The trip and its itinerary will be removed.'**
  String get tripDetailDeleteBody;

  /// No description provided for @tripDetailLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this trip?'**
  String get tripDetailLeaveTitle;

  /// No description provided for @tripDetailLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'You will lose access to this itinerary.'**
  String get tripDetailLeaveBody;

  /// No description provided for @tripDetailDeleted.
  ///
  /// In en, this message translates to:
  /// **'Trip deleted.'**
  String get tripDetailDeleted;

  /// No description provided for @tripDetailDay.
  ///
  /// In en, this message translates to:
  /// **'Day {number}'**
  String tripDetailDay(int number);

  /// No description provided for @tripDetailNoItems.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for this day.'**
  String get tripDetailNoItems;

  /// No description provided for @tripDetailAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add to this day'**
  String get tripDetailAddItem;

  /// No description provided for @tripDetailReadOnly.
  ///
  /// In en, this message translates to:
  /// **'You can view this trip but not edit it.'**
  String get tripDetailReadOnly;

  /// No description provided for @tripDetailItems.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String tripDetailItems(int count);

  /// No description provided for @tripDetailMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get tripDetailMoveUp;

  /// No description provided for @tripDetailMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get tripDetailMoveDown;

  /// No description provided for @tripDetailOpenMap.
  ///
  /// In en, this message translates to:
  /// **'Open in maps'**
  String get tripDetailOpenMap;

  /// No description provided for @itemTypePlace.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get itemTypePlace;

  /// No description provided for @itemTypeMeal.
  ///
  /// In en, this message translates to:
  /// **'Meal'**
  String get itemTypeMeal;

  /// No description provided for @itemTypeHotel.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get itemTypeHotel;

  /// No description provided for @itemTypeFlight.
  ///
  /// In en, this message translates to:
  /// **'Flight'**
  String get itemTypeFlight;

  /// No description provided for @itemTypeTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get itemTypeTransfer;

  /// No description provided for @itemTypeActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get itemTypeActivity;

  /// No description provided for @itemTypeNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get itemTypeNote;

  /// No description provided for @itemStatusPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get itemStatusPlanned;

  /// No description provided for @itemStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get itemStatusDone;

  /// No description provided for @itemStatusSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get itemStatusSkipped;

  /// No description provided for @itemStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get itemStatusCancelled;

  /// No description provided for @itemFormAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to itinerary'**
  String get itemFormAddTitle;

  /// No description provided for @itemFormEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get itemFormEditTitle;

  /// No description provided for @itemFormType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get itemFormType;

  /// No description provided for @itemFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get itemFormTitle;

  /// No description provided for @itemFormTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a title.'**
  String get itemFormTitleRequired;

  /// No description provided for @itemFormStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get itemFormStart;

  /// No description provided for @itemFormEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get itemFormEnd;

  /// No description provided for @itemFormNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get itemFormNotes;

  /// No description provided for @itemFormStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get itemFormStatus;

  /// No description provided for @itemFormPickPlace.
  ///
  /// In en, this message translates to:
  /// **'Search a place (optional)'**
  String get itemFormPickPlace;

  /// No description provided for @itemFormTimeOrder.
  ///
  /// In en, this message translates to:
  /// **'End time must be after start time.'**
  String get itemFormTimeOrder;

  /// No description provided for @itemFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get itemFormSave;

  /// No description provided for @itemFormDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete item'**
  String get itemFormDelete;

  /// No description provided for @itemFormNoTime.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get itemFormNoTime;

  /// No description provided for @placePickerHint.
  ///
  /// In en, this message translates to:
  /// **'Search places in Da Nang, Hue, Hoi An'**
  String get placePickerHint;

  /// No description provided for @placePickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No places found.'**
  String get placePickerEmpty;

  /// No description provided for @tripConflict.
  ///
  /// In en, this message translates to:
  /// **'Someone else changed this trip. Refreshed with the latest version.'**
  String get tripConflict;

  /// No description provided for @membersTitle.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get membersTitle;

  /// No description provided for @membersInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite by email'**
  String get membersInvite;

  /// No description provided for @membersInviteEmail.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get membersInviteEmail;

  /// No description provided for @membersInviteMessage.
  ///
  /// In en, this message translates to:
  /// **'Message (optional)'**
  String get membersInviteMessage;

  /// No description provided for @membersInviteSend.
  ///
  /// In en, this message translates to:
  /// **'Send invitation'**
  String get membersInviteSend;

  /// No description provided for @membersInviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent.'**
  String get membersInviteSent;

  /// No description provided for @membersPending.
  ///
  /// In en, this message translates to:
  /// **'Pending invitations'**
  String get membersPending;

  /// No description provided for @membersRoleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get membersRoleOwner;

  /// No description provided for @membersRoleEditor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get membersRoleEditor;

  /// No description provided for @membersRoleViewer.
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get membersRoleViewer;

  /// No description provided for @membersRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get membersRemove;

  /// No description provided for @membersRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this member?'**
  String get membersRemoveTitle;

  /// No description provided for @membersYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get membersYou;

  /// No description provided for @membersInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get membersInvalidEmail;

  /// No description provided for @invitesBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'You have trip invitations'**
  String get invitesBannerTitle;

  /// No description provided for @invitesFrom.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you as {role}'**
  String invitesFrom(String name, String role);

  /// No description provided for @invitesAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get invitesAccept;

  /// No description provided for @invitesDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get invitesDecline;

  /// No description provided for @invitesAccepted.
  ///
  /// In en, this message translates to:
  /// **'You joined the trip.'**
  String get invitesAccepted;

  /// No description provided for @invitesDeclined.
  ///
  /// In en, this message translates to:
  /// **'Invitation declined.'**
  String get invitesDeclined;

  /// No description provided for @joinTitle.
  ///
  /// In en, this message translates to:
  /// **'Join a trip'**
  String get joinTitle;

  /// No description provided for @joinInvitedTo.
  ///
  /// In en, this message translates to:
  /// **'You are invited to'**
  String get joinInvitedTo;

  /// No description provided for @joinAsRole.
  ///
  /// In en, this message translates to:
  /// **'as {role}'**
  String joinAsRole(String role);

  /// No description provided for @joinNotPending.
  ///
  /// In en, this message translates to:
  /// **'This invitation is no longer valid.'**
  String get joinNotPending;

  /// No description provided for @joinMissingToken.
  ///
  /// In en, this message translates to:
  /// **'The invitation link is incomplete.'**
  String get joinMissingToken;

  /// No description provided for @budgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip budget'**
  String get budgetTitle;

  /// No description provided for @budgetTotal.
  ///
  /// In en, this message translates to:
  /// **'Total budget'**
  String get budgetTotal;

  /// No description provided for @budgetPerDay.
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get budgetPerDay;

  /// No description provided for @budgetPerPerson.
  ///
  /// In en, this message translates to:
  /// **'Per person'**
  String get budgetPerPerson;

  /// No description provided for @budgetNotSet.
  ///
  /// In en, this message translates to:
  /// **'No budget set yet. Edit the trip to add one.'**
  String get budgetNotSet;

  /// No description provided for @budgetEdit.
  ///
  /// In en, this message translates to:
  /// **'Set budget'**
  String get budgetEdit;

  /// No description provided for @calendarNoTrips.
  ///
  /// In en, this message translates to:
  /// **'No trips on this day.'**
  String get calendarNoTrips;

  /// No description provided for @exportHeader.
  ///
  /// In en, this message translates to:
  /// **'{name}, {destination}'**
  String exportHeader(String destination, String name);

  /// No description provided for @exportDay.
  ///
  /// In en, this message translates to:
  /// **'Day {number} ({date})'**
  String exportDay(String date, int number);

  /// No description provided for @exportEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned'**
  String get exportEmpty;

  /// No description provided for @reviewNone.
  ///
  /// In en, this message translates to:
  /// **'No traveler reviews yet'**
  String get reviewNone;

  /// No description provided for @reviewCount.
  ///
  /// In en, this message translates to:
  /// **'{count} reviews'**
  String reviewCount(int count);

  /// No description provided for @reviewWrite.
  ///
  /// In en, this message translates to:
  /// **'Write a review'**
  String get reviewWrite;

  /// No description provided for @reviewEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit review'**
  String get reviewEdit;

  /// No description provided for @reviewDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete review'**
  String get reviewDelete;

  /// No description provided for @reviewDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your review?'**
  String get reviewDeleteTitle;

  /// No description provided for @reviewHint.
  ///
  /// In en, this message translates to:
  /// **'Share your experience (at least 10 characters)'**
  String get reviewHint;

  /// No description provided for @reviewTooShort.
  ///
  /// In en, this message translates to:
  /// **'Please write at least 10 characters.'**
  String get reviewTooShort;

  /// No description provided for @reviewSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit review'**
  String get reviewSubmit;

  /// No description provided for @reviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Traveler reviews are unavailable right now.'**
  String get reviewUnavailable;

  /// No description provided for @placeCommunityReviews.
  ///
  /// In en, this message translates to:
  /// **'Traveler reviews'**
  String get placeCommunityReviews;

  /// No description provided for @placeNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby places'**
  String get placeNearby;

  /// No description provided for @placeShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get placeShare;

  /// No description provided for @placeCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get placeCall;

  /// No description provided for @placeWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get placeWebsite;

  /// No description provided for @placePhotoCount.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String placePhotoCount(String current, String total);

  /// No description provided for @addToTripTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to a trip'**
  String get addToTripTitle;

  /// No description provided for @addToTripPickDay.
  ///
  /// In en, this message translates to:
  /// **'Choose a day'**
  String get addToTripPickDay;

  /// No description provided for @addToTripNoTrips.
  ///
  /// In en, this message translates to:
  /// **'Create a trip first, then add places to it.'**
  String get addToTripNoTrips;

  /// No description provided for @addToTripDone.
  ///
  /// In en, this message translates to:
  /// **'Added to your itinerary.'**
  String get addToTripDone;

  /// No description provided for @addToTripConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add to {day}'**
  String addToTripConfirm(String day);

  /// No description provided for @locationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission is needed to show nearby places.'**
  String get locationDenied;

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not get your location.'**
  String get locationUnavailable;

  /// No description provided for @exploreNearMe.
  ///
  /// In en, this message translates to:
  /// **'Near me'**
  String get exploreNearMe;

  /// No description provided for @exploreRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get exploreRecent;

  /// No description provided for @exploreClearRecent.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get exploreClearRecent;

  /// No description provided for @exploreMoreInSection.
  ///
  /// In en, this message translates to:
  /// **'More places'**
  String get exploreMoreInSection;

  /// No description provided for @savedNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No saved places match your search.'**
  String get savedNoMatch;

  /// No description provided for @aiTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Planner'**
  String get aiTitle;

  /// No description provided for @aiSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask TripSense to plan your next trip.'**
  String get aiSubtitle;

  /// No description provided for @aiNewChat.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get aiNewChat;

  /// No description provided for @aiChatDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get aiChatDefaultTitle;

  /// No description provided for @aiEmptyHistory.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet. Start one below.'**
  String get aiEmptyHistory;

  /// No description provided for @aiRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent conversations'**
  String get aiRecent;

  /// No description provided for @aiQuickPrompts.
  ///
  /// In en, this message translates to:
  /// **'Try asking'**
  String get aiQuickPrompts;

  /// No description provided for @aiPromptDanang.
  ///
  /// In en, this message translates to:
  /// **'Plan a 3 day trip in Da Nang'**
  String get aiPromptDanang;

  /// No description provided for @aiPromptHoian.
  ///
  /// In en, this message translates to:
  /// **'Best street food in Hoi An'**
  String get aiPromptHoian;

  /// No description provided for @aiPromptHue.
  ///
  /// In en, this message translates to:
  /// **'A relaxed weekend in Hue'**
  String get aiPromptHue;

  /// No description provided for @aiPromptBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget trip for 2 people'**
  String get aiPromptBudget;

  /// No description provided for @aiInputHint.
  ///
  /// In en, this message translates to:
  /// **'Ask about places, plans, budget…'**
  String get aiInputHint;

  /// No description provided for @aiSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get aiSend;

  /// No description provided for @aiStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get aiStop;

  /// No description provided for @aiThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get aiThinking;

  /// No description provided for @aiRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get aiRename;

  /// No description provided for @aiRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename conversation'**
  String get aiRenameTitle;

  /// No description provided for @aiDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get aiDelete;

  /// No description provided for @aiDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this conversation?'**
  String get aiDeleteTitle;

  /// No description provided for @aiProposalTitle.
  ///
  /// In en, this message translates to:
  /// **'Itinerary draft'**
  String get aiProposalTitle;

  /// No description provided for @aiProposalCreate.
  ///
  /// In en, this message translates to:
  /// **'Save as a trip'**
  String get aiProposalCreate;

  /// No description provided for @aiProposalAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to linked trip'**
  String get aiProposalAdd;

  /// No description provided for @aiProposalApplied.
  ///
  /// In en, this message translates to:
  /// **'Saved to your trips'**
  String get aiProposalApplied;

  /// No description provided for @aiProposalOpenTrip.
  ///
  /// In en, this message translates to:
  /// **'Open trip'**
  String get aiProposalOpenTrip;

  /// No description provided for @aiProposalCreated.
  ///
  /// In en, this message translates to:
  /// **'Trip created: {name}'**
  String aiProposalCreated(String name);

  /// No description provided for @aiLinkedTrip.
  ///
  /// In en, this message translates to:
  /// **'Linked to a trip'**
  String get aiLinkedTrip;

  /// No description provided for @aiPlacesAdd.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get aiPlacesAdd;

  /// No description provided for @aiLinkTrip.
  ///
  /// In en, this message translates to:
  /// **'Link to a trip'**
  String get aiLinkTrip;

  /// No description provided for @communityTitle.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get communityTitle;

  /// No description provided for @communitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Stories and itineraries from fellow travelers.'**
  String get communitySubtitle;

  /// No description provided for @communityFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get communityFilterAll;

  /// No description provided for @communityFilterPosts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get communityFilterPosts;

  /// No description provided for @communityFilterTrips.
  ///
  /// In en, this message translates to:
  /// **'Shared trips'**
  String get communityFilterTrips;

  /// No description provided for @communityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No posts yet. Be the first to share!'**
  String get communityEmpty;

  /// No description provided for @communityNewPost.
  ///
  /// In en, this message translates to:
  /// **'New post'**
  String get communityNewPost;

  /// No description provided for @communitySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved posts'**
  String get communitySaved;

  /// No description provided for @communityTrending.
  ///
  /// In en, this message translates to:
  /// **'Trending destinations'**
  String get communityTrending;

  /// No description provided for @communityCreators.
  ///
  /// In en, this message translates to:
  /// **'Suggested creators'**
  String get communityCreators;

  /// No description provided for @communityShares.
  ///
  /// In en, this message translates to:
  /// **'{count} shares'**
  String communityShares(int count);

  /// No description provided for @communityFollowers.
  ///
  /// In en, this message translates to:
  /// **'{count} followers'**
  String communityFollowers(int count);

  /// No description provided for @communityFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get communityFollow;

  /// No description provided for @communityFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get communityFollowing;

  /// No description provided for @postLike.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get postLike;

  /// No description provided for @postComment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get postComment;

  /// No description provided for @postSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get postSave;

  /// No description provided for @postDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete post'**
  String get postDelete;

  /// No description provided for @postDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this post?'**
  String get postDeleteTitle;

  /// No description provided for @postReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get postReport;

  /// No description provided for @postReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Why are you reporting this?'**
  String get postReportTitle;

  /// No description provided for @postReportSent.
  ///
  /// In en, this message translates to:
  /// **'Thanks, we will review it.'**
  String get postReportSent;

  /// No description provided for @reportSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get reportSpam;

  /// No description provided for @reportHarassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment'**
  String get reportHarassment;

  /// No description provided for @reportDangerous.
  ///
  /// In en, this message translates to:
  /// **'Dangerous content'**
  String get reportDangerous;

  /// No description provided for @reportPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get reportPrivacy;

  /// No description provided for @reportMisinformation.
  ///
  /// In en, this message translates to:
  /// **'Misinformation'**
  String get reportMisinformation;

  /// No description provided for @reportOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reportOther;

  /// No description provided for @postDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get postDetailTitle;

  /// No description provided for @postSharedTrip.
  ///
  /// In en, this message translates to:
  /// **'Shared trip'**
  String get postSharedTrip;

  /// No description provided for @postSharedTripMeta.
  ///
  /// In en, this message translates to:
  /// **'{days} days, {items} places'**
  String postSharedTripMeta(String days, String items);

  /// No description provided for @postImportTrip.
  ///
  /// In en, this message translates to:
  /// **'Import into my trips'**
  String get postImportTrip;

  /// No description provided for @postImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import this trip'**
  String get postImportTitle;

  /// No description provided for @postImportDone.
  ///
  /// In en, this message translates to:
  /// **'Trip imported: {name}'**
  String postImportDone(String name);

  /// No description provided for @commentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get commentsTitle;

  /// No description provided for @commentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No comments yet.'**
  String get commentsEmpty;

  /// No description provided for @commentsHint.
  ///
  /// In en, this message translates to:
  /// **'Write a comment…'**
  String get commentsHint;

  /// No description provided for @commentsReplyTo.
  ///
  /// In en, this message translates to:
  /// **'Replying to {name}'**
  String commentsReplyTo(String name);

  /// No description provided for @commentsReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get commentsReply;

  /// No description provided for @commentsSend.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get commentsSend;

  /// No description provided for @composeTitle.
  ///
  /// In en, this message translates to:
  /// **'Create post'**
  String get composeTitle;

  /// No description provided for @composeHint.
  ///
  /// In en, this message translates to:
  /// **'Share your trip story…'**
  String get composeHint;

  /// No description provided for @composeAddPhotos.
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get composeAddPhotos;

  /// No description provided for @composeMaxPhotos.
  ///
  /// In en, this message translates to:
  /// **'You can add up to {count} photos.'**
  String composeMaxPhotos(int count);

  /// No description provided for @composePublish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get composePublish;

  /// No description provided for @composeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write something or add a photo.'**
  String get composeEmpty;

  /// No description provided for @composeShareTripTitle.
  ///
  /// In en, this message translates to:
  /// **'Share trip'**
  String get composeShareTripTitle;

  /// No description provided for @composeCaption.
  ///
  /// In en, this message translates to:
  /// **'Caption (optional)'**
  String get composeCaption;

  /// No description provided for @composeVisibility.
  ///
  /// In en, this message translates to:
  /// **'Who can see this'**
  String get composeVisibility;

  /// No description provided for @composeVisPublic.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get composeVisPublic;

  /// No description provided for @composeVisUnlisted.
  ///
  /// In en, this message translates to:
  /// **'Link only'**
  String get composeVisUnlisted;

  /// No description provided for @composeVisPrivate.
  ///
  /// In en, this message translates to:
  /// **'Only me'**
  String get composeVisPrivate;

  /// No description provided for @composeConsent.
  ///
  /// In en, this message translates to:
  /// **'I agree to publish this itinerary snapshot.'**
  String get composeConsent;

  /// No description provided for @composeSharePublish.
  ///
  /// In en, this message translates to:
  /// **'Share trip'**
  String get composeSharePublish;

  /// No description provided for @composePublished.
  ///
  /// In en, this message translates to:
  /// **'Published.'**
  String get composePublished;

  /// No description provided for @userPostsTitle.
  ///
  /// In en, this message translates to:
  /// **'Traveler'**
  String get userPostsTitle;

  /// No description provided for @userPostsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No posts from this traveler yet.'**
  String get userPostsEmpty;

  /// No description provided for @chatTabAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get chatTabAll;

  /// No description provided for @chatTabRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get chatTabRequests;

  /// No description provided for @chatEmpty.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet. Search for a traveler to say hi.'**
  String get chatEmpty;

  /// No description provided for @chatMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Type a message…'**
  String get chatMessageHint;

  /// No description provided for @chatSeen.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get chatSeen;

  /// No description provided for @chatRequestBanner.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to chat with you.'**
  String chatRequestBanner(String name);

  /// No description provided for @chatRequestPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name} to accept your message.'**
  String chatRequestPending(String name);

  /// No description provided for @chatDeclined.
  ///
  /// In en, this message translates to:
  /// **'This conversation was declined.'**
  String get chatDeclined;

  /// No description provided for @chatReported.
  ///
  /// In en, this message translates to:
  /// **'Report sent.'**
  String get chatReported;

  /// No description provided for @chatOfferAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept offer'**
  String get chatOfferAccept;

  /// No description provided for @chatOfferDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get chatOfferDecline;

  /// No description provided for @chatOfferStatus.
  ///
  /// In en, this message translates to:
  /// **'Status: {status}'**
  String chatOfferStatus(String status);

  /// No description provided for @chatOfferAccepted.
  ///
  /// In en, this message translates to:
  /// **'Offer accepted.'**
  String get chatOfferAccepted;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'You are all caught up.'**
  String get notificationsEmpty;

  /// No description provided for @notificationsMarkAll.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get notificationsMarkAll;

  /// No description provided for @notificationsTripInvite.
  ///
  /// In en, this message translates to:
  /// **'Trip invitation'**
  String get notificationsTripInvite;

  /// No description provided for @notificationsChat.
  ///
  /// In en, this message translates to:
  /// **'New messages'**
  String get notificationsChat;

  /// No description provided for @notificationsChatBody.
  ///
  /// In en, this message translates to:
  /// **'{count} unread messages'**
  String notificationsChatBody(int count);

  /// No description provided for @notificationsBooking.
  ///
  /// In en, this message translates to:
  /// **'Booking update'**
  String get notificationsBooking;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileNoBio.
  ///
  /// In en, this message translates to:
  /// **'No bio yet.'**
  String get profileNoBio;

  /// No description provided for @profileTrips.
  ///
  /// In en, this message translates to:
  /// **'My trips'**
  String get profileTrips;

  /// No description provided for @profilePosts.
  ///
  /// In en, this message translates to:
  /// **'My posts'**
  String get profilePosts;

  /// No description provided for @profileNoTrips.
  ///
  /// In en, this message translates to:
  /// **'No trips yet.'**
  String get profileNoTrips;

  /// No description provided for @profileNoPosts.
  ///
  /// In en, this message translates to:
  /// **'No posts yet.'**
  String get profileNoPosts;

  /// No description provided for @profileSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get profileSeeAll;

  /// No description provided for @editProfileName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get editProfileName;

  /// No description provided for @editProfileBio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get editProfileBio;

  /// No description provided for @editProfileLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get editProfileLocation;

  /// No description provided for @editProfileChangeAvatar.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get editProfileChangeAvatar;

  /// No description provided for @editProfileChangeCover.
  ///
  /// In en, this message translates to:
  /// **'Change cover'**
  String get editProfileChangeCover;

  /// No description provided for @editProfileSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get editProfileSave;

  /// No description provided for @editProfileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile updated.'**
  String get editProfileSaved;

  /// No description provided for @editProfileNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a display name.'**
  String get editProfileNameRequired;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'Device language'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsTheme;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsPreferences.
  ///
  /// In en, this message translates to:
  /// **'Travel preferences'**
  String get settingsPreferences;

  /// No description provided for @settingsLogoutAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out everywhere?'**
  String get settingsLogoutAllTitle;

  /// No description provided for @settingsLogoutAllBody.
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again on every device.'**
  String get settingsLogoutAllBody;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// No description provided for @passwordCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get passwordCurrent;

  /// No description provided for @passwordNew.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get passwordNew;

  /// No description provided for @passwordConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get passwordConfirm;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get passwordMismatch;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get passwordTooShort;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password.'**
  String get passwordRequired;

  /// No description provided for @passwordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Password updated.'**
  String get passwordUpdated;

  /// No description provided for @passwordGoogleOnly.
  ///
  /// In en, this message translates to:
  /// **'This account signs in with Google and has no password.'**
  String get passwordGoogleOnly;

  /// No description provided for @prefsTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel preferences'**
  String get prefsTitle;

  /// No description provided for @prefsIntro.
  ///
  /// In en, this message translates to:
  /// **'These choices tune your recommendations.'**
  String get prefsIntro;

  /// No description provided for @prefsSave.
  ///
  /// In en, this message translates to:
  /// **'Save preferences'**
  String get prefsSave;

  /// No description provided for @prefsSaved.
  ///
  /// In en, this message translates to:
  /// **'Preferences saved.'**
  String get prefsSaved;

  /// No description provided for @prefsTravelParty.
  ///
  /// In en, this message translates to:
  /// **'Who do you travel with?'**
  String get prefsTravelParty;

  /// No description provided for @prefsBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get prefsBudget;

  /// No description provided for @prefsStay.
  ///
  /// In en, this message translates to:
  /// **'Stay style'**
  String get prefsStay;

  /// No description provided for @prefsFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get prefsFood;

  /// No description provided for @prefsActivity.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get prefsActivity;

  /// No description provided for @supportFaq.
  ///
  /// In en, this message translates to:
  /// **'Frequently asked questions'**
  String get supportFaq;

  /// No description provided for @supportFaq4Q.
  ///
  /// In en, this message translates to:
  /// **'How do I change my language or theme?'**
  String get supportFaq4Q;

  /// No description provided for @supportFaq4A.
  ///
  /// In en, this message translates to:
  /// **'Open Settings from the avatar menu.'**
  String get supportFaq4A;

  /// No description provided for @supportContact.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get supportContact;

  /// No description provided for @supportEmail.
  ///
  /// In en, this message translates to:
  /// **'Email support'**
  String get supportEmail;

  /// No description provided for @supportTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms & privacy'**
  String get supportTerms;

  /// No description provided for @supportCases.
  ///
  /// In en, this message translates to:
  /// **'My support requests'**
  String get supportCases;

  /// No description provided for @reservationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reservations'**
  String get reservationsTitle;

  /// No description provided for @reservationsDiscover.
  ///
  /// In en, this message translates to:
  /// **'Book services'**
  String get reservationsDiscover;

  /// No description provided for @reservationsTabHotels.
  ///
  /// In en, this message translates to:
  /// **'Hotels'**
  String get reservationsTabHotels;

  /// No description provided for @reservationsTabRestaurants.
  ///
  /// In en, this message translates to:
  /// **'Dining'**
  String get reservationsTabRestaurants;

  /// No description provided for @reservationsTabGuides.
  ///
  /// In en, this message translates to:
  /// **'Guides'**
  String get reservationsTabGuides;

  /// No description provided for @reservationsTabRentals.
  ///
  /// In en, this message translates to:
  /// **'Rentals'**
  String get reservationsTabRentals;

  /// No description provided for @reservationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing booked yet.'**
  String get reservationsEmpty;

  /// No description provided for @reservationsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get reservationsCancel;

  /// No description provided for @reservationsCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking?'**
  String get reservationsCancelTitle;

  /// No description provided for @reservationsCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled.'**
  String get reservationsCancelled;

  /// No description provided for @reservationsStatus.
  ///
  /// In en, this message translates to:
  /// **'Status: {status}'**
  String reservationsStatus(String status);

  /// No description provided for @reservationsGetHelp.
  ///
  /// In en, this message translates to:
  /// **'Get help'**
  String get reservationsGetHelp;

  /// No description provided for @hotelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Find a stay'**
  String get hotelsTitle;

  /// No description provided for @hotelsDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get hotelsDestination;

  /// No description provided for @hotelsDates.
  ///
  /// In en, this message translates to:
  /// **'Check-in / check-out'**
  String get hotelsDates;

  /// No description provided for @hotelsGuests.
  ///
  /// In en, this message translates to:
  /// **'Guests'**
  String get hotelsGuests;

  /// No description provided for @hotelsRooms.
  ///
  /// In en, this message translates to:
  /// **'Rooms'**
  String get hotelsRooms;

  /// No description provided for @hotelsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search stays'**
  String get hotelsSearch;

  /// No description provided for @hotelsNone.
  ///
  /// In en, this message translates to:
  /// **'No rooms available for these dates.'**
  String get hotelsNone;

  /// No description provided for @hotelsNights.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 night} other{{count} nights}}'**
  String hotelsNights(int count);

  /// No description provided for @hotelsRoomsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String hotelsRoomsLeft(int count);

  /// No description provided for @hotelsBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get hotelsBook;

  /// No description provided for @hotelsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reserve this room?'**
  String get hotelsConfirmTitle;

  /// No description provided for @hotelsConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your request goes to the hotel. After the hotel confirms, you pay at the property.'**
  String get hotelsConfirmBody;

  /// No description provided for @hotelsHoldCreated.
  ///
  /// In en, this message translates to:
  /// **'Request sent to the hotel.'**
  String get hotelsHoldCreated;

  /// No description provided for @hotelBookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get hotelBookingTitle;

  /// No description provided for @hotelBookingHoldUntil.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the hotel until {time}'**
  String hotelBookingHoldUntil(String time);

  /// No description provided for @hotelBookingFreeCancel.
  ///
  /// In en, this message translates to:
  /// **'Free cancellation until {time}'**
  String hotelBookingFreeCancel(String time);

  /// No description provided for @hotelBookingTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get hotelBookingTotal;

  /// No description provided for @restaurantsTitle.
  ///
  /// In en, this message translates to:
  /// **'Restaurants'**
  String get restaurantsTitle;

  /// No description provided for @restaurantsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search restaurants'**
  String get restaurantsSearch;

  /// No description provided for @restaurantsNone.
  ///
  /// In en, this message translates to:
  /// **'No restaurants found.'**
  String get restaurantsNone;

  /// No description provided for @restaurantMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get restaurantMenu;

  /// No description provided for @restaurantReserve.
  ///
  /// In en, this message translates to:
  /// **'Request a table'**
  String get restaurantReserve;

  /// No description provided for @restaurantDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get restaurantDate;

  /// No description provided for @restaurantParty.
  ///
  /// In en, this message translates to:
  /// **'Party size'**
  String get restaurantParty;

  /// No description provided for @restaurantNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes for the restaurant'**
  String get restaurantNotes;

  /// No description provided for @restaurantPickSlot.
  ///
  /// In en, this message translates to:
  /// **'Choose a time'**
  String get restaurantPickSlot;

  /// No description provided for @restaurantNoSlots.
  ///
  /// In en, this message translates to:
  /// **'No tables available on this day.'**
  String get restaurantNoSlots;

  /// No description provided for @restaurantSend.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get restaurantSend;

  /// No description provided for @restaurantSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. The restaurant will confirm soon.'**
  String get restaurantSent;

  /// No description provided for @restaurantHours.
  ///
  /// In en, this message translates to:
  /// **'Opening hours'**
  String get restaurantHours;

  /// No description provided for @restaurantParties.
  ///
  /// In en, this message translates to:
  /// **'{adults} adults, {children} children'**
  String restaurantParties(int adults, int children);

  /// No description provided for @guidesMyRequests.
  ///
  /// In en, this message translates to:
  /// **'My requests'**
  String get guidesMyRequests;

  /// No description provided for @guidesTitle.
  ///
  /// In en, this message translates to:
  /// **'Local guides'**
  String get guidesTitle;

  /// No description provided for @guidesNone.
  ///
  /// In en, this message translates to:
  /// **'No guides available yet.'**
  String get guidesNone;

  /// No description provided for @guidesExperience.
  ///
  /// In en, this message translates to:
  /// **'{years} years of experience'**
  String guidesExperience(int years);

  /// No description provided for @guidesPackages.
  ///
  /// In en, this message translates to:
  /// **'Packages'**
  String get guidesPackages;

  /// No description provided for @guidesRequest.
  ///
  /// In en, this message translates to:
  /// **'Request this package'**
  String get guidesRequest;

  /// No description provided for @guidesPaused.
  ///
  /// In en, this message translates to:
  /// **'Not accepting requests'**
  String get guidesPaused;

  /// No description provided for @guidesLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get guidesLanguages;

  /// No description provided for @inquiryTitle.
  ///
  /// In en, this message translates to:
  /// **'Request a consultation'**
  String get inquiryTitle;

  /// No description provided for @inquiryGoals.
  ///
  /// In en, this message translates to:
  /// **'What would you like to experience?'**
  String get inquiryGoals;

  /// No description provided for @inquiryGoalsRequired.
  ///
  /// In en, this message translates to:
  /// **'Tell the guide what you need.'**
  String get inquiryGoalsRequired;

  /// No description provided for @inquiryDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get inquiryDates;

  /// No description provided for @inquiryAdults.
  ///
  /// In en, this message translates to:
  /// **'Adults'**
  String get inquiryAdults;

  /// No description provided for @inquiryChildren.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get inquiryChildren;

  /// No description provided for @inquiryDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration (hours)'**
  String get inquiryDuration;

  /// No description provided for @inquiryBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget (VND)'**
  String get inquiryBudget;

  /// No description provided for @inquirySupport.
  ///
  /// In en, this message translates to:
  /// **'Special requests'**
  String get inquirySupport;

  /// No description provided for @inquirySend.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get inquirySend;

  /// No description provided for @inquirySent.
  ///
  /// In en, this message translates to:
  /// **'Request sent to the guide.'**
  String get inquirySent;

  /// No description provided for @inquiryWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw request'**
  String get inquiryWithdraw;

  /// No description provided for @inquiryDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Consultation'**
  String get inquiryDetailTitle;

  /// No description provided for @inquiryMyTitle.
  ///
  /// In en, this message translates to:
  /// **'My guide requests'**
  String get inquiryMyTitle;

  /// No description provided for @rentalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Rentals'**
  String get rentalsTitle;

  /// No description provided for @rentalsNone.
  ///
  /// In en, this message translates to:
  /// **'No rental items available.'**
  String get rentalsNone;

  /// No description provided for @rentalsPerDay.
  ///
  /// In en, this message translates to:
  /// **'{price} / day'**
  String rentalsPerDay(String price);

  /// No description provided for @rentalsDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit {price}'**
  String rentalsDeposit(String price);

  /// No description provided for @rentalsBook.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get rentalsBook;

  /// No description provided for @rentalsPickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get rentalsPickup;

  /// No description provided for @rentalsReturn.
  ///
  /// In en, this message translates to:
  /// **'Return'**
  String get rentalsReturn;

  /// No description provided for @rentalsQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get rentalsQuantity;

  /// No description provided for @rentalsName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get rentalsName;

  /// No description provided for @rentalsPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get rentalsPhone;

  /// No description provided for @rentalsNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get rentalsNote;

  /// No description provided for @rentalsSend.
  ///
  /// In en, this message translates to:
  /// **'Confirm rental'**
  String get rentalsSend;

  /// No description provided for @rentalsBooked.
  ///
  /// In en, this message translates to:
  /// **'Rental requested.'**
  String get rentalsBooked;

  /// No description provided for @rentalsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the pickup and return times.'**
  String get rentalsInvalid;

  /// No description provided for @supportCasesTitle.
  ///
  /// In en, this message translates to:
  /// **'Support requests'**
  String get supportCasesTitle;

  /// No description provided for @supportCasesNone.
  ///
  /// In en, this message translates to:
  /// **'You have no support requests.'**
  String get supportCasesNone;

  /// No description provided for @supportCaseNew.
  ///
  /// In en, this message translates to:
  /// **'Describe the problem'**
  String get supportCaseNew;

  /// No description provided for @supportCaseSend.
  ///
  /// In en, this message translates to:
  /// **'Send to support'**
  String get supportCaseSend;

  /// No description provided for @supportCaseSent.
  ///
  /// In en, this message translates to:
  /// **'Support request sent.'**
  String get supportCaseSent;

  /// No description provided for @supportCaseCatPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment or refund'**
  String get supportCaseCatPayment;

  /// No description provided for @supportCaseCatDates.
  ///
  /// In en, this message translates to:
  /// **'Change dates or guests'**
  String get supportCaseCatDates;

  /// No description provided for @supportCaseCatCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Check-in issue'**
  String get supportCaseCatCheckIn;

  /// No description provided for @supportCaseCatOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get supportCaseCatOther;

  /// No description provided for @supportCaseRequired.
  ///
  /// In en, this message translates to:
  /// **'Describe what happened.'**
  String get supportCaseRequired;

  /// No description provided for @inquiryBudgetMin.
  ///
  /// In en, this message translates to:
  /// **'From (VND)'**
  String get inquiryBudgetMin;

  /// No description provided for @inquiryBudgetMax.
  ///
  /// In en, this message translates to:
  /// **'To (VND)'**
  String get inquiryBudgetMax;

  /// No description provided for @aiGreeting.
  ///
  /// In en, this message translates to:
  /// **'Where to next?'**
  String get aiGreeting;

  /// No description provided for @postEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit post'**
  String get postEdit;

  /// No description provided for @voucherAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a voucher'**
  String get voucherAdd;

  /// No description provided for @voucherRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get voucherRemove;

  /// No description provided for @voucherTitle.
  ///
  /// In en, this message translates to:
  /// **'Available vouchers'**
  String get voucherTitle;

  /// No description provided for @voucherNone.
  ///
  /// In en, this message translates to:
  /// **'No vouchers available right now.'**
  String get voucherNone;

  /// No description provided for @voucherApplied.
  ///
  /// In en, this message translates to:
  /// **'Voucher applied.'**
  String get voucherApplied;

  /// No description provided for @chatLoadEarlier.
  ///
  /// In en, this message translates to:
  /// **'Load earlier messages'**
  String get chatLoadEarlier;

  /// No description provided for @toolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip tools'**
  String get toolsTitle;

  /// No description provided for @toolsChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get toolsChecklist;

  /// No description provided for @toolsIdeas.
  ///
  /// In en, this message translates to:
  /// **'Ideas'**
  String get toolsIdeas;

  /// No description provided for @toolsReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get toolsReminders;

  /// No description provided for @toolsSafety.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get toolsSafety;

  /// No description provided for @toolsOpen.
  ///
  /// In en, this message translates to:
  /// **'Checklist, ideas & safety'**
  String get toolsOpen;

  /// No description provided for @checklistAdd.
  ///
  /// In en, this message translates to:
  /// **'Add an item'**
  String get checklistAdd;

  /// No description provided for @checklistProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String checklistProgress(int done, int total);

  /// No description provided for @checklistDocuments.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get checklistDocuments;

  /// No description provided for @checklistClothing.
  ///
  /// In en, this message translates to:
  /// **'Clothing'**
  String get checklistClothing;

  /// No description provided for @checklistMedical.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get checklistMedical;

  /// No description provided for @checklistTodo.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get checklistTodo;

  /// No description provided for @checklistPreset1.
  ///
  /// In en, this message translates to:
  /// **'ID / passport'**
  String get checklistPreset1;

  /// No description provided for @checklistPreset2.
  ///
  /// In en, this message translates to:
  /// **'Tickets and hotel confirmations'**
  String get checklistPreset2;

  /// No description provided for @checklistPreset3.
  ///
  /// In en, this message translates to:
  /// **'Travel insurance'**
  String get checklistPreset3;

  /// No description provided for @checklistPreset4.
  ///
  /// In en, this message translates to:
  /// **'Weather-appropriate clothes and swimwear'**
  String get checklistPreset4;

  /// No description provided for @checklistPreset5.
  ///
  /// In en, this message translates to:
  /// **'Rain jacket or umbrella'**
  String get checklistPreset5;

  /// No description provided for @checklistPreset6.
  ///
  /// In en, this message translates to:
  /// **'Sunscreen and insect repellent'**
  String get checklistPreset6;

  /// No description provided for @checklistPreset7.
  ///
  /// In en, this message translates to:
  /// **'Basic medicine and first-aid kit'**
  String get checklistPreset7;

  /// No description provided for @checklistPreset8.
  ///
  /// In en, this message translates to:
  /// **'Power bank and charger'**
  String get checklistPreset8;

  /// No description provided for @checklistPreset9.
  ///
  /// In en, this message translates to:
  /// **'Switch off appliances at home'**
  String get checklistPreset9;

  /// No description provided for @checklistPreset10.
  ///
  /// In en, this message translates to:
  /// **'Cash or QR payment ready'**
  String get checklistPreset10;

  /// No description provided for @ideasAdd.
  ///
  /// In en, this message translates to:
  /// **'Suggest an activity'**
  String get ideasAdd;

  /// No description provided for @ideasEmpty.
  ///
  /// In en, this message translates to:
  /// **'No ideas yet. Suggest the first one.'**
  String get ideasEmpty;

  /// No description provided for @ideasPin.
  ///
  /// In en, this message translates to:
  /// **'Add to a day'**
  String get ideasPin;

  /// No description provided for @ideasPinned.
  ///
  /// In en, this message translates to:
  /// **'Added to your itinerary.'**
  String get ideasPinned;

  /// No description provided for @ideasDelete.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get ideasDelete;

  /// No description provided for @remindersIntro.
  ///
  /// In en, this message translates to:
  /// **'TripSense can\'t send reminders yet. Your choices are saved on this device for when it can.'**
  String get remindersIntro;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @checklistRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed \"{item}\"'**
  String checklistRemoved(String item);

  /// No description provided for @reminders1Day.
  ///
  /// In en, this message translates to:
  /// **'1 day before the trip'**
  String get reminders1Day;

  /// No description provided for @reminders3Days.
  ///
  /// In en, this message translates to:
  /// **'3 days before the trip'**
  String get reminders3Days;

  /// No description provided for @remindersActivity.
  ///
  /// In en, this message translates to:
  /// **'1 hour before each activity'**
  String get remindersActivity;

  /// No description provided for @safetyHotlines.
  ///
  /// In en, this message translates to:
  /// **'Emergency numbers'**
  String get safetyHotlines;

  /// No description provided for @safetyPolice.
  ///
  /// In en, this message translates to:
  /// **'Police'**
  String get safetyPolice;

  /// No description provided for @safetyAmbulance.
  ///
  /// In en, this message translates to:
  /// **'Ambulance'**
  String get safetyAmbulance;

  /// No description provided for @safetyFire.
  ///
  /// In en, this message translates to:
  /// **'Fire and rescue'**
  String get safetyFire;

  /// No description provided for @safetyTips.
  ///
  /// In en, this message translates to:
  /// **'Safety tips'**
  String get safetyTips;

  /// No description provided for @safetyTip1Title.
  ///
  /// In en, this message translates to:
  /// **'Keep documents safe'**
  String get safetyTip1Title;

  /// No description provided for @safetyTip1Body.
  ///
  /// In en, this message translates to:
  /// **'Leave originals in the hotel safe and carry copies or photos.'**
  String get safetyTip1Body;

  /// No description provided for @safetyTip2Title.
  ///
  /// In en, this message translates to:
  /// **'Getting around'**
  String get safetyTip2Title;

  /// No description provided for @safetyTip2Body.
  ///
  /// In en, this message translates to:
  /// **'Prefer ride apps that show the plate number and the fare.'**
  String get safetyTip2Body;

  /// No description provided for @safetyTip3Title.
  ///
  /// In en, this message translates to:
  /// **'Weather and sea'**
  String get safetyTip3Title;

  /// No description provided for @safetyTip3Body.
  ///
  /// In en, this message translates to:
  /// **'Watch beach warning flags (red means no swimming) and storm forecasts.'**
  String get safetyTip3Body;

  /// No description provided for @tripDetailClone.
  ///
  /// In en, this message translates to:
  /// **'Duplicate trip'**
  String get tripDetailClone;

  /// No description provided for @tripCloneNote.
  ///
  /// In en, this message translates to:
  /// **'Copy of \"{name}\"'**
  String tripCloneNote(String name);

  /// No description provided for @tripCloneDone.
  ///
  /// In en, this message translates to:
  /// **'Trip duplicated.'**
  String get tripCloneDone;

  /// No description provided for @aiModel.
  ///
  /// In en, this message translates to:
  /// **'AI model'**
  String get aiModel;

  /// No description provided for @briefTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip details'**
  String get briefTitle;

  /// No description provided for @briefWhere.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get briefWhere;

  /// No description provided for @briefWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get briefWhen;

  /// No description provided for @briefWho.
  ///
  /// In en, this message translates to:
  /// **'Who'**
  String get briefWho;

  /// No description provided for @briefBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get briefBudget;

  /// No description provided for @briefBudgetFlexible.
  ///
  /// In en, this message translates to:
  /// **'Flexible budget'**
  String get briefBudgetFlexible;

  /// No description provided for @briefEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get briefEdit;

  /// No description provided for @rentalsStorePickup.
  ///
  /// In en, this message translates to:
  /// **'Pick up at store'**
  String get rentalsStorePickup;

  /// No description provided for @rentalsDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get rentalsDelivery;

  /// No description provided for @rentalsAddress.
  ///
  /// In en, this message translates to:
  /// **'Delivery address'**
  String get rentalsAddress;

  /// No description provided for @rentalsDeliveryFee.
  ///
  /// In en, this message translates to:
  /// **'Delivery fee {fee}'**
  String rentalsDeliveryFee(String fee);

  /// No description provided for @postVisibilityUpdated.
  ///
  /// In en, this message translates to:
  /// **'Visibility updated.'**
  String get postVisibilityUpdated;

  /// No description provided for @guidesArea.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get guidesArea;

  /// No description provided for @guidesTopic.
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get guidesTopic;

  /// No description provided for @exploreGreetingGuest.
  ///
  /// In en, this message translates to:
  /// **'Welcome to TripSense'**
  String get exploreGreetingGuest;

  /// No description provided for @exploreHeadline.
  ///
  /// In en, this message translates to:
  /// **'Where will you wander today?'**
  String get exploreHeadline;

  /// No description provided for @commonBackHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Explore'**
  String get commonBackHome;

  /// No description provided for @hotelBookingAwaiting.
  ///
  /// In en, this message translates to:
  /// **'Request sent. Waiting for the hotel to confirm.'**
  String get hotelBookingAwaiting;

  /// No description provided for @hotelBookingConfirmed.
  ///
  /// In en, this message translates to:
  /// **'The hotel confirmed your stay. You pay at the property.'**
  String get hotelBookingConfirmed;

  /// No description provided for @hotelBookingPayAtHotel.
  ///
  /// In en, this message translates to:
  /// **'Pay at the hotel'**
  String get hotelBookingPayAtHotel;

  /// No description provided for @startupSignInInstead.
  ///
  /// In en, this message translates to:
  /// **'Go to sign in'**
  String get startupSignInInstead;

  /// No description provided for @statusHeld.
  ///
  /// In en, this message translates to:
  /// **'Waiting for confirmation'**
  String get statusHeld;

  /// No description provided for @statusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get statusConfirmed;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @statusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get statusExpired;

  /// No description provided for @statusCheckedIn.
  ///
  /// In en, this message translates to:
  /// **'Checked in'**
  String get statusCheckedIn;

  /// No description provided for @statusCheckedOut.
  ///
  /// In en, this message translates to:
  /// **'Checked out'**
  String get statusCheckedOut;

  /// No description provided for @statusNoShow.
  ///
  /// In en, this message translates to:
  /// **'No show'**
  String get statusNoShow;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get statusAccepted;

  /// No description provided for @statusDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get statusDeclined;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @statusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get statusPaid;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @statusWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get statusWithdrawn;

  /// No description provided for @statusInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get statusInUse;

  /// No description provided for @statusReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get statusReturned;

  /// No description provided for @statusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get statusOpen;

  /// No description provided for @statusAssigned.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get statusAssigned;

  /// No description provided for @statusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get statusResolved;

  /// No description provided for @tripEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit trip'**
  String get tripEditTitle;

  /// No description provided for @tripItemEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get tripItemEdit;

  /// No description provided for @hotelsBanner.
  ///
  /// In en, this message translates to:
  /// **'Send a request and pay at the property.'**
  String get hotelsBanner;

  /// No description provided for @profileSectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About you'**
  String get profileSectionAbout;

  /// No description provided for @bookingFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get bookingFrom;

  /// No description provided for @bookingTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get bookingTo;

  /// No description provided for @tripToolsShort.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get tripToolsShort;

  /// No description provided for @tripShareShort.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get tripShareShort;

  /// No description provided for @tripStopsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} stops'**
  String tripStopsCount(int count);

  /// No description provided for @plannerProposalDetails.
  ///
  /// In en, this message translates to:
  /// **'See day by day'**
  String get plannerProposalDetails;

  /// No description provided for @plannerReplyMore.
  ///
  /// In en, this message translates to:
  /// **'Read the full reply'**
  String get plannerReplyMore;

  /// No description provided for @plannerReplyLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get plannerReplyLess;

  /// No description provided for @liveTitle.
  ///
  /// In en, this message translates to:
  /// **'Group location'**
  String get liveTitle;

  /// No description provided for @liveYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get liveYou;

  /// No description provided for @liveShare.
  ///
  /// In en, this message translates to:
  /// **'Share my location'**
  String get liveShare;

  /// No description provided for @liveStop.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get liveStop;

  /// No description provided for @liveSharingBar.
  ///
  /// In en, this message translates to:
  /// **'You are sharing your location, {minutes} min left'**
  String liveSharingBar(int minutes);

  /// No description provided for @liveConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Share your location with this trip?'**
  String get liveConsentTitle;

  /// No description provided for @liveConsentWho.
  ///
  /// In en, this message translates to:
  /// **'Only members of this trip can see it.'**
  String get liveConsentWho;

  /// No description provided for @liveConsentDuration.
  ///
  /// In en, this message translates to:
  /// **'Sharing stops by itself after the time you choose.'**
  String get liveConsentDuration;

  /// No description provided for @liveConsentNoHistory.
  ///
  /// In en, this message translates to:
  /// **'Your route is not saved. Only your latest position is kept, for a few seconds.'**
  String get liveConsentNoHistory;

  /// No description provided for @liveConsentProvider.
  ///
  /// In en, this message translates to:
  /// **'To work out travel time, positions are sent to our map provider without names.'**
  String get liveConsentProvider;

  /// No description provided for @liveDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Sharing time'**
  String get liveDurationLabel;

  /// No description provided for @liveDurationOption.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String liveDurationOption(int minutes);

  /// No description provided for @liveStart.
  ///
  /// In en, this message translates to:
  /// **'Start sharing'**
  String get liveStart;

  /// No description provided for @livePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Location access was not allowed. Allow it to share.'**
  String get livePermissionDenied;

  /// No description provided for @livePermissionForever.
  ///
  /// In en, this message translates to:
  /// **'Location access is blocked. Turn it on in your phone\'s settings.'**
  String get livePermissionForever;

  /// No description provided for @liveServiceOff.
  ///
  /// In en, this message translates to:
  /// **'Location is switched off. Turn it on and try again.'**
  String get liveServiceOff;

  /// No description provided for @liveListTitle.
  ///
  /// In en, this message translates to:
  /// **'Who is sharing'**
  String get liveListTitle;

  /// No description provided for @liveEmpty.
  ///
  /// In en, this message translates to:
  /// **'No one is sharing right now.'**
  String get liveEmpty;

  /// No description provided for @liveMoving.
  ///
  /// In en, this message translates to:
  /// **'Moving ~{speed} km/h'**
  String liveMoving(int speed);

  /// No description provided for @liveStill.
  ///
  /// In en, this message translates to:
  /// **'Standing still'**
  String get liveStill;

  /// No description provided for @liveAgoSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s ago'**
  String liveAgoSeconds(int seconds);

  /// No description provided for @liveLostSignal.
  ///
  /// In en, this message translates to:
  /// **'Signal lost'**
  String get liveLostSignal;

  /// No description provided for @liveArrived.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get liveArrived;

  /// No description provided for @liveCloser.
  ///
  /// In en, this message translates to:
  /// **'Getting closer'**
  String get liveCloser;

  /// No description provided for @liveFarther.
  ///
  /// In en, this message translates to:
  /// **'Moving away'**
  String get liveFarther;

  /// No description provided for @liveEstimate.
  ///
  /// In en, this message translates to:
  /// **'estimate'**
  String get liveEstimate;

  /// No description provided for @livePlantFlag.
  ///
  /// In en, this message translates to:
  /// **'Plant a meeting flag'**
  String get livePlantFlag;

  /// No description provided for @livePickHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the map to choose the spot.'**
  String get livePickHint;

  /// No description provided for @liveUseMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get liveUseMyLocation;

  /// No description provided for @liveFlagLabelHint.
  ///
  /// In en, this message translates to:
  /// **'Name the spot (optional)'**
  String get liveFlagLabelHint;

  /// No description provided for @liveTravelModeLabel.
  ///
  /// In en, this message translates to:
  /// **'How will people get there?'**
  String get liveTravelModeLabel;

  /// No description provided for @liveWalk.
  ///
  /// In en, this message translates to:
  /// **'On foot'**
  String get liveWalk;

  /// No description provided for @liveMoto.
  ///
  /// In en, this message translates to:
  /// **'Motorbike'**
  String get liveMoto;

  /// No description provided for @liveCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get liveCar;

  /// No description provided for @liveSendFlag.
  ///
  /// In en, this message translates to:
  /// **'Send to {count} members'**
  String liveSendFlag(int count);

  /// No description provided for @liveRemoveFlag.
  ///
  /// In en, this message translates to:
  /// **'Remove flag'**
  String get liveRemoveFlag;

  /// No description provided for @liveFollowMe.
  ///
  /// In en, this message translates to:
  /// **'Follow my location'**
  String get liveFollowMe;

  /// No description provided for @liveRoutesHide.
  ///
  /// In en, this message translates to:
  /// **'Hide my route'**
  String get liveRoutesHide;

  /// No description provided for @liveRoutesShow.
  ///
  /// In en, this message translates to:
  /// **'Show my route'**
  String get liveRoutesShow;

  /// No description provided for @liveFitAll.
  ///
  /// In en, this message translates to:
  /// **'See everyone'**
  String get liveFitAll;

  /// No description provided for @liveDaysAll.
  ///
  /// In en, this message translates to:
  /// **'All days'**
  String get liveDaysAll;

  /// No description provided for @liveDaysHidden.
  ///
  /// In en, this message translates to:
  /// **'Hide places'**
  String get liveDaysHidden;

  /// No description provided for @liveNoPosition.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 place has no position} other{{count} places have no position}}'**
  String liveNoPosition(int count);

  /// No description provided for @liveRoutesPending.
  ///
  /// In en, this message translates to:
  /// **'No road route yet for {names}. Trying again.'**
  String liveRoutesPending(String names);

  /// No description provided for @liveSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get liveSearchClear;

  /// No description provided for @liveSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching address found.'**
  String get liveSearchEmpty;

  /// No description provided for @liveSearchError.
  ///
  /// In en, this message translates to:
  /// **'Could not search addresses right now. You can still tap the map to choose a point.'**
  String get liveSearchError;

  /// No description provided for @liveSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Type at least 3 characters.'**
  String get liveSearchHint;

  /// No description provided for @liveSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Find an address'**
  String get liveSearchLabel;

  /// No description provided for @liveSearchLoading.
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get liveSearchLoading;

  /// No description provided for @liveSearchPicked.
  ///
  /// In en, this message translates to:
  /// **'Selected: {address}'**
  String liveSearchPicked(String address);

  /// No description provided for @liveSearchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'House number, street or place'**
  String get liveSearchPlaceholder;

  /// No description provided for @liveSearchResolveError.
  ///
  /// In en, this message translates to:
  /// **'Could not get the location of this address. Try another one.'**
  String get liveSearchResolveError;

  /// No description provided for @liveFlagBanner.
  ///
  /// In en, this message translates to:
  /// **'{name} planted a meeting flag'**
  String liveFlagBanner(String name);

  /// No description provided for @liveFlagBannerNamed.
  ///
  /// In en, this message translates to:
  /// **'{name} planted a meeting flag at {place}'**
  String liveFlagBannerNamed(String name, String place);

  /// No description provided for @liveViewFlag.
  ///
  /// In en, this message translates to:
  /// **'View on map'**
  String get liveViewFlag;

  /// No description provided for @liveDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get liveDismiss;

  /// No description provided for @liveLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the group map.'**
  String get liveLoadError;

  /// No description provided for @liveDisabled.
  ///
  /// In en, this message translates to:
  /// **'Group location is not available right now.'**
  String get liveDisabled;

  /// No description provided for @liveFlagSent.
  ///
  /// In en, this message translates to:
  /// **'Flag sent to the group.'**
  String get liveFlagSent;

  /// No description provided for @liveFlagRemoved.
  ///
  /// In en, this message translates to:
  /// **'Flag removed.'**
  String get liveFlagRemoved;

  /// No description provided for @liveSharingStarted.
  ///
  /// In en, this message translates to:
  /// **'You are sharing your location.'**
  String get liveSharingStarted;

  /// No description provided for @liveSharingStopped.
  ///
  /// In en, this message translates to:
  /// **'Sharing stopped.'**
  String get liveSharingStopped;

  /// No description provided for @liveAskGoing.
  ///
  /// In en, this message translates to:
  /// **'{name} planted a flag at {place}. Are you going there?'**
  String liveAskGoing(String name, String place);

  /// No description provided for @liveAskGoingNoPlace.
  ///
  /// In en, this message translates to:
  /// **'{name} planted a meeting flag. Are you going there?'**
  String liveAskGoingNoPlace(String name);

  /// No description provided for @liveAnswerShareToRoute.
  ///
  /// In en, this message translates to:
  /// **'You are going. Share your location to see your route.'**
  String get liveAnswerShareToRoute;

  /// No description provided for @liveAnswerYes.
  ///
  /// In en, this message translates to:
  /// **'Go there'**
  String get liveAnswerYes;

  /// No description provided for @liveAnswerNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get liveAnswerNo;

  /// No description provided for @liveAnswerGoing.
  ///
  /// In en, this message translates to:
  /// **'You are going.'**
  String get liveAnswerGoing;

  /// No description provided for @liveAnswerDeclined.
  ///
  /// In en, this message translates to:
  /// **'You are not going.'**
  String get liveAnswerDeclined;

  /// No description provided for @liveStopGoing.
  ///
  /// In en, this message translates to:
  /// **'You are going. Tap to cancel'**
  String get liveStopGoing;

  /// No description provided for @liveStartGoing.
  ///
  /// In en, this message translates to:
  /// **'You are not going. Tap to join'**
  String get liveStartGoing;

  /// No description provided for @liveMemberGoing.
  ///
  /// In en, this message translates to:
  /// **'Going to the flag'**
  String get liveMemberGoing;

  /// No description provided for @liveMemberDeclined.
  ///
  /// In en, this message translates to:
  /// **'Not going'**
  String get liveMemberDeclined;

  /// No description provided for @liveMemberPending.
  ///
  /// In en, this message translates to:
  /// **'No answer yet'**
  String get liveMemberPending;

  /// No description provided for @liveFlagTitle.
  ///
  /// In en, this message translates to:
  /// **'Meeting flag'**
  String get liveFlagTitle;

  /// No description provided for @liveFlagBy.
  ///
  /// In en, this message translates to:
  /// **'Planted by {name}'**
  String liveFlagBy(String name);

  /// No description provided for @liveMinUnit.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get liveMinUnit;

  /// No description provided for @liveHourUnit.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get liveHourUnit;

  /// No description provided for @liveRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get liveRetry;

  /// No description provided for @liveMemberFallback.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get liveMemberFallback;

  /// No description provided for @placeShowMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get placeShowMore;

  /// No description provided for @placeShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get placeShowLess;

  /// No description provided for @rentalsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search bikes and gear'**
  String get rentalsSearch;

  /// No description provided for @accountViewProfile.
  ///
  /// In en, this message translates to:
  /// **'View your profile'**
  String get accountViewProfile;

  /// No description provided for @exploreExploring.
  ///
  /// In en, this message translates to:
  /// **'Exploring'**
  String get exploreExploring;

  /// No description provided for @tripStartsIn.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Starts today} =1{Starts tomorrow} other{In {days} days}}'**
  String tripStartsIn(int days);

  /// No description provided for @tripUnderway.
  ///
  /// In en, this message translates to:
  /// **'Happening now'**
  String get tripUnderway;

  /// No description provided for @tripNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a trip name'**
  String get tripNameRequired;

  /// No description provided for @tripDestinationRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a destination'**
  String get tripDestinationRequired;

  /// No description provided for @tripDatesRequired.
  ///
  /// In en, this message translates to:
  /// **'Pick a start and an end date'**
  String get tripDatesRequired;

  /// No description provided for @exploreSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'Type a place, dish or cafe name.'**
  String get exploreSearchEmpty;

  /// No description provided for @guideInquiriesEmpty.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t sent any requests yet.'**
  String get guideInquiriesEmpty;

  /// No description provided for @guideInquiriesBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse guides'**
  String get guideInquiriesBrowse;

  /// No description provided for @authVerifySubtitleNoEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code from your email.'**
  String get authVerifySubtitleNoEmail;

  /// No description provided for @restaurantNeedTime.
  ///
  /// In en, this message translates to:
  /// **'Pick a time to send your request.'**
  String get restaurantNeedTime;

  /// No description provided for @budgetNote.
  ///
  /// In en, this message translates to:
  /// **'Split from the total by the trip\'s days and travelers.'**
  String get budgetNote;

  /// No description provided for @budgetChange.
  ///
  /// In en, this message translates to:
  /// **'Edit budget'**
  String get budgetChange;

  /// No description provided for @communityBack.
  ///
  /// In en, this message translates to:
  /// **'Back to Community'**
  String get communityBack;

  /// No description provided for @validationEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get validationEmailRequired;

  /// No description provided for @validationPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get validationPasswordRequired;

  /// No description provided for @validationNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a display name'**
  String get validationNameRequired;

  /// No description provided for @validationItemTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter what you will do'**
  String get validationItemTitleRequired;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @supportCaseHint.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get supportCaseHint;

  /// No description provided for @prefsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get prefsEdit;

  /// No description provided for @prefsParty.
  ///
  /// In en, this message translates to:
  /// **'Travels with'**
  String get prefsParty;

  /// No description provided for @profileMyPosts.
  ///
  /// In en, this message translates to:
  /// **'Your posts'**
  String get profileMyPosts;

  /// No description provided for @profileStatTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get profileStatTrips;

  /// No description provided for @profileStatPosts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get profileStatPosts;

  /// No description provided for @profileStatSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get profileStatSaved;

  /// No description provided for @budgetAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a budget'**
  String get budgetAdd;

  /// No description provided for @plannerFieldWhere.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get plannerFieldWhere;

  /// No description provided for @statusSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get statusSubmitted;

  /// No description provided for @introTagline.
  ///
  /// In en, this message translates to:
  /// **'Your trip starts here'**
  String get introTagline;

  /// No description provided for @plannerGreeting.
  ///
  /// In en, this message translates to:
  /// **'Where do you want to go today?'**
  String get plannerGreeting;

  /// No description provided for @plannerGreetingName.
  ///
  /// In en, this message translates to:
  /// **'Where do you want to go today, {name}?'**
  String plannerGreetingName(String name);

  /// No description provided for @plannerGreetingBody.
  ///
  /// In en, this message translates to:
  /// **'Describe the trip you want, or pick a few details below.'**
  String get plannerGreetingBody;

  /// No description provided for @plannerPillDays.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get plannerPillDays;

  /// No description provided for @plannerPillWho.
  ///
  /// In en, this message translates to:
  /// **'Who with'**
  String get plannerPillWho;

  /// No description provided for @plannerPromptPlace.
  ///
  /// In en, this message translates to:
  /// **'Plan a trip to {place}.'**
  String plannerPromptPlace(String place);

  /// No description provided for @plannerPromptDays.
  ///
  /// In en, this message translates to:
  /// **'The trip lasts {days} days.'**
  String plannerPromptDays(int days);

  /// No description provided for @statusRequested.
  ///
  /// In en, this message translates to:
  /// **'Awaiting confirmation'**
  String get statusRequested;

  /// No description provided for @statusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get statusInProgress;

  /// No description provided for @statusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get statusClosed;

  /// No description provided for @errCodeWrong.
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t right. Check the code in your newest email.'**
  String get errCodeWrong;

  /// No description provided for @errCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Tap resend to get a new one.'**
  String get errCodeExpired;

  /// No description provided for @errCodeTooManyTries.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong tries. Tap resend to get a new code.'**
  String get errCodeTooManyTries;

  /// No description provided for @errEmailAlreadyVerified.
  ///
  /// In en, this message translates to:
  /// **'This email is already verified. You can sign in.'**
  String get errEmailAlreadyVerified;

  /// No description provided for @errEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'This email already has an account. Sign in instead.'**
  String get errEmailTaken;

  /// No description provided for @formDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard what you entered?'**
  String get formDiscardTitle;

  /// No description provided for @formDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get formDiscard;

  /// No description provided for @formKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get formKeepEditing;

  /// No description provided for @chatDeclineTitle.
  ///
  /// In en, this message translates to:
  /// **'Decline messages from {name}?'**
  String chatDeclineTitle(String name);

  /// No description provided for @liveOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get liveOpenSettings;

  /// No description provided for @rentalsNameNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter the name of the person renting.'**
  String get rentalsNameNeeded;

  /// No description provided for @rentalsPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a phone number the rental company can reach you on.'**
  String get rentalsPhoneInvalid;

  /// No description provided for @rentalsAddressNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter the delivery address.'**
  String get rentalsAddressNeeded;

  /// No description provided for @tripTravelersInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 1 to 100 people'**
  String get tripTravelersInvalid;

  /// No description provided for @errTripDatesHaveStops.
  ///
  /// In en, this message translates to:
  /// **'There are stops on the days you\'re removing. Delete those stops first, then change the dates.'**
  String get errTripDatesHaveStops;

  /// No description provided for @composeWarningDatesHidden.
  ///
  /// In en, this message translates to:
  /// **'This trip hasn\'t ended, so exact dates and times will be hidden.'**
  String get composeWarningDatesHidden;

  /// No description provided for @composeWarningPrivateRemoved.
  ///
  /// In en, this message translates to:
  /// **'Private details from the itinerary won\'t appear in the post.'**
  String get composeWarningPrivateRemoved;

  /// No description provided for @tripItemTimeInvalid.
  ///
  /// In en, this message translates to:
  /// **'The end time must be after the start time'**
  String get tripItemTimeInvalid;

  /// No description provided for @tripJoinToTrips.
  ///
  /// In en, this message translates to:
  /// **'Go to your trips'**
  String get tripJoinToTrips;

  /// No description provided for @authResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {seconds}s'**
  String authResendIn(int seconds);

  /// No description provided for @composeDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this post?'**
  String get composeDiscardTitle;

  /// No description provided for @composeDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'The text and photos you added won\'t be saved.'**
  String get composeDiscardBody;

  /// No description provided for @composeDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get composeDiscard;

  /// No description provided for @composeKeepWriting.
  ///
  /// In en, this message translates to:
  /// **'Keep writing'**
  String get composeKeepWriting;

  /// No description provided for @tripMemberRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from this trip?'**
  String tripMemberRemoveTitle(String name);

  /// No description provided for @tripMemberRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'They will no longer be able to see or edit the itinerary.'**
  String get tripMemberRemoveBody;

  /// No description provided for @onbBudgetAmountNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount to continue'**
  String get onbBudgetAmountNeeded;

  /// No description provided for @onbBudgetTierNeeded.
  ///
  /// In en, this message translates to:
  /// **'Pick a spending level to continue'**
  String get onbBudgetTierNeeded;

  /// No description provided for @reviewStarLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star} other{{count} stars}}'**
  String reviewStarLabel(int count);

  /// No description provided for @pricePerHour.
  ///
  /// In en, this message translates to:
  /// **'{price} / hour'**
  String pricePerHour(String price);

  /// No description provided for @pricePerDay.
  ///
  /// In en, this message translates to:
  /// **'{price} / day'**
  String pricePerDay(String price);

  /// No description provided for @pricePerPerson.
  ///
  /// In en, this message translates to:
  /// **'{price} / person'**
  String pricePerPerson(String price);

  /// No description provided for @pricePerGroup.
  ///
  /// In en, this message translates to:
  /// **'{price} / group'**
  String pricePerGroup(String price);

  /// No description provided for @stepperDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease {label}'**
  String stepperDecrease(String label);

  /// No description provided for @stepperIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase {label}'**
  String stepperIncrease(String label);

  /// No description provided for @plannerFieldDays.
  ///
  /// In en, this message translates to:
  /// **'How many days?'**
  String get plannerFieldDays;

  /// No description provided for @plannerFieldWho.
  ///
  /// In en, this message translates to:
  /// **'Who\'s going?'**
  String get plannerFieldWho;

  /// No description provided for @plannerFieldBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get plannerFieldBudget;

  /// No description provided for @plannerOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get plannerOptional;

  /// No description provided for @plannerOtherPlace.
  ///
  /// In en, this message translates to:
  /// **'Somewhere else'**
  String get plannerOtherPlace;

  /// No description provided for @plannerOtherPlaceField.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get plannerOtherPlaceField;

  /// No description provided for @plannerDaysCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String plannerDaysCount(int count);

  /// No description provided for @plannerWhoSolo.
  ///
  /// In en, this message translates to:
  /// **'Solo'**
  String get plannerWhoSolo;

  /// No description provided for @plannerWhoCouple.
  ///
  /// In en, this message translates to:
  /// **'Couple'**
  String get plannerWhoCouple;

  /// No description provided for @plannerWhoFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get plannerWhoFamily;

  /// No description provided for @plannerWhoFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get plannerWhoFriends;

  /// No description provided for @plannerBudgetLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get plannerBudgetLow;

  /// No description provided for @plannerBudgetMid.
  ///
  /// In en, this message translates to:
  /// **'Mid-range'**
  String get plannerBudgetMid;

  /// No description provided for @plannerBudgetHigh.
  ///
  /// In en, this message translates to:
  /// **'Comfortable'**
  String get plannerBudgetHigh;

  /// No description provided for @plannerStartCta.
  ///
  /// In en, this message translates to:
  /// **'Plan my trip'**
  String get plannerStartCta;

  /// No description provided for @plannerStartPickFirst.
  ///
  /// In en, this message translates to:
  /// **'Pick a destination to start'**
  String get plannerStartPickFirst;

  /// No description provided for @plannerPrompt.
  ///
  /// In en, this message translates to:
  /// **'Plan {days} days in {place}.'**
  String plannerPrompt(int days, String place);

  /// No description provided for @plannerPromptWho.
  ///
  /// In en, this message translates to:
  /// **'Travelling as: {who}.'**
  String plannerPromptWho(String who);

  /// No description provided for @plannerPromptBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget: {budget}.'**
  String plannerPromptBudget(String budget);

  /// No description provided for @plannerRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent plans'**
  String get plannerRecent;

  /// No description provided for @plannerSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get plannerSeeAll;

  /// No description provided for @plannerTryThese.
  ///
  /// In en, this message translates to:
  /// **'Or try one of these'**
  String get plannerTryThese;

  /// No description provided for @plannerBarUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Not saved as a trip yet'**
  String get plannerBarUnsaved;

  /// No description provided for @plannerViewDays.
  ///
  /// In en, this message translates to:
  /// **'View day by day'**
  String get plannerViewDays;

  /// No description provided for @plannerInputHintStart.
  ///
  /// In en, this message translates to:
  /// **'Ask TripSense...'**
  String get plannerInputHintStart;

  /// No description provided for @plannerInputHintPlan.
  ///
  /// In en, this message translates to:
  /// **'What should change?'**
  String get plannerInputHintPlan;

  /// No description provided for @plannerJumpLatest.
  ///
  /// In en, this message translates to:
  /// **'Jump to the latest message'**
  String get plannerJumpLatest;

  /// No description provided for @briefMissing.
  ///
  /// In en, this message translates to:
  /// **'Still needed: {fields}'**
  String briefMissing(String fields);

  /// No description provided for @briefComplete.
  ///
  /// In en, this message translates to:
  /// **'All details are in'**
  String get briefComplete;

  /// No description provided for @briefStop.
  ///
  /// In en, this message translates to:
  /// **'Stop this plan'**
  String get briefStop;

  /// No description provided for @briefStopBody.
  ///
  /// In en, this message translates to:
  /// **'The trip details you entered will be dropped. The conversation is kept.'**
  String get briefStopBody;

  /// No description provided for @briefKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get briefKeep;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll need to sign in again to see your trips and plans.'**
  String get logoutConfirmBody;

  /// No description provided for @plannerShowTabs.
  ///
  /// In en, this message translates to:
  /// **'Switch page'**
  String get plannerShowTabs;

  /// No description provided for @plannerStarterTitle.
  ///
  /// In en, this message translates to:
  /// **'Or try asking'**
  String get plannerStarterTitle;

  /// No description provided for @plannerStarter1.
  ///
  /// In en, this message translates to:
  /// **'Plan 3 days in Da Nang for two people'**
  String get plannerStarter1;

  /// No description provided for @plannerStarter2.
  ///
  /// In en, this message translates to:
  /// **'Suggest a day of good food around Da Nang'**
  String get plannerStarter2;

  /// No description provided for @plannerStarter3.
  ///
  /// In en, this message translates to:
  /// **'A cheap weekend of beaches and coffee'**
  String get plannerStarter3;

  /// No description provided for @reservationsBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything you booked'**
  String get reservationsBannerTitle;

  /// No description provided for @reservationsBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Rooms, tables and rides you booked.'**
  String get reservationsBannerBody;

  /// No description provided for @communityBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Where did you just go?'**
  String get communityBannerTitle;

  /// No description provided for @communityBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Tell people about it, or share your itinerary.'**
  String get communityBannerBody;

  /// No description provided for @hotelsBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Find a place to sleep'**
  String get hotelsBannerTitle;

  /// No description provided for @calendarBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Where you are, day by day'**
  String get calendarBannerTitle;

  /// No description provided for @calendarBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Your trips and plans by date.'**
  String get calendarBannerBody;

  /// No description provided for @settingsBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Make the app yours'**
  String get settingsBannerTitle;

  /// No description provided for @settingsBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Theme, language and your account.'**
  String get settingsBannerBody;

  /// No description provided for @supportBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'How can we help?'**
  String get supportBannerTitle;

  /// No description provided for @supportBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Quick answers, or write to TripSense.'**
  String get supportBannerBody;

  /// No description provided for @postItineraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Itinerary'**
  String get postItineraryTitle;

  /// No description provided for @postViewItinerary.
  ///
  /// In en, this message translates to:
  /// **'View itinerary'**
  String get postViewItinerary;

  /// No description provided for @postItineraryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This post only has a summary. The author has not published the daily itinerary.'**
  String get postItineraryUnavailable;

  /// No description provided for @composePickTrip.
  ///
  /// In en, this message translates to:
  /// **'Choose a trip to share'**
  String get composePickTrip;

  /// No description provided for @composeChangeTrip.
  ///
  /// In en, this message translates to:
  /// **'Change trip'**
  String get composeChangeTrip;

  /// No description provided for @composeNoTrips.
  ///
  /// In en, this message translates to:
  /// **'You have no trips yet. Create one in the Trips tab, then come back to share it.'**
  String get composeNoTrips;

  /// No description provided for @composeItineraryPreview.
  ///
  /// In en, this message translates to:
  /// **'People will see this itinerary'**
  String get composeItineraryPreview;

  /// No description provided for @savedAllPlaces.
  ///
  /// In en, this message translates to:
  /// **'All places'**
  String get savedAllPlaces;

  /// No description provided for @placeSavedIn.
  ///
  /// In en, this message translates to:
  /// **'Saved in'**
  String get placeSavedIn;

  /// No description provided for @placeSavedChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get placeSavedChange;

  /// No description provided for @postItineraryPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish the daily itinerary'**
  String get postItineraryPublish;

  /// No description provided for @postItineraryUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update the shared itinerary'**
  String get postItineraryUpdate;

  /// No description provided for @postItineraryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Agree and publish'**
  String get postItineraryConfirm;

  /// No description provided for @composePhotoType.
  ///
  /// In en, this message translates to:
  /// **'Only JPG, PNG, WebP or AVIF photos can be posted. The others were skipped.'**
  String get composePhotoType;

  /// No description provided for @authSocialRejected.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in with {provider}. Try again later, or sign in with your email.'**
  String authSocialRejected(String provider);

  /// No description provided for @authSocialEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'This email already has a TripSense account. Sign in with your email and password.'**
  String get authSocialEmailTaken;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
