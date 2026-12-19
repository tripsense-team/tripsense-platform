// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'TripSense';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonBack => 'Back';

  @override
  String get commonLogout => 'Log out';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get commonEmpty => 'Nothing here yet';

  @override
  String get navExplore => 'Explore';

  @override
  String get navTrips => 'Trips';

  @override
  String get navAiPlanner => 'Planner';

  @override
  String get navCommunity => 'Community';

  @override
  String get navProfile => 'Profile';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get errNetwork => 'No internet connection. Please check your network.';

  @override
  String get errTimeout => 'The request took too long. Please try again.';

  @override
  String get errUnauthorized =>
      'Your session has expired. Please sign in again.';

  @override
  String get errForbidden =>
      'Your account is not activated or has been suspended.';

  @override
  String get errNotFound => 'We couldn\'t find what you were looking for.';

  @override
  String get errConflict => 'This already exists. Please check and try again.';

  @override
  String get errValidation =>
      'Some information is invalid. Please check and try again.';

  @override
  String get errRateLimited => 'Too many attempts. Please wait a moment.';

  @override
  String get errServer =>
      'Something went wrong on our side. Please try again later.';

  @override
  String get errUnknown => 'Something went wrong. Please try again.';

  @override
  String errIncident(String id) {
    return 'Reference: $id';
  }

  @override
  String get errBadCredentials => 'Incorrect email or password.';

  @override
  String get errWebOnlyRole =>
      'This account is managed on the TripSense website. Please sign in there.';

  @override
  String get authWelcomeTitle => 'Welcome to TripSense';

  @override
  String get authWelcomeSubtitle =>
      'Plan your trip day by day and keep it in one place.';

  @override
  String get authLoginTitle => 'Sign in';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authLoginButton => 'Sign in';

  @override
  String get authContinue => 'Continue';

  @override
  String get authPasswordStepTitle => 'Enter password';

  @override
  String get authChangeEmail => 'Change';

  @override
  String get tripLinkAdd => 'Add to a trip';

  @override
  String get tripLinkLinked => 'In a trip';

  @override
  String get tripLinkRemove => 'Remove from trip';

  @override
  String get tripLinkRemoveTitle => 'Remove this booking from its trip?';

  @override
  String get tripLinkNoTrips => 'You do not have a trip yet. Create one first.';

  @override
  String get reviewHelpful => 'Helpful';

  @override
  String get reviewCompanionTitle => 'Who did you go with?';

  @override
  String get reviewHighlightsTitle => 'What stood out? (up to 5)';

  @override
  String get reviewTagSolo => 'Solo';

  @override
  String get reviewTagCouple => 'Couple';

  @override
  String get reviewTagFamily => 'Family';

  @override
  String get reviewTagFriends => 'Friends';

  @override
  String get reviewTagBusiness => 'Business';

  @override
  String get reviewTagClean => 'Clean';

  @override
  String get reviewTagLocation => 'Great location';

  @override
  String get reviewTagValue => 'Good value';

  @override
  String get reviewTagStaff => 'Friendly staff';

  @override
  String get reviewTagScenic => 'Scenic';

  @override
  String get reviewTagFood => 'Good food';

  @override
  String get reviewTagQuiet => 'Quiet';

  @override
  String get reviewTagKids => 'Family friendly';

  @override
  String get expTitle => 'Trip expenses';

  @override
  String get expShort => 'Expenses';

  @override
  String get expAdd => 'Add expense';

  @override
  String get expEdit => 'Edit expense';

  @override
  String get expOk => 'OK';

  @override
  String get expRetry => 'Try again';

  @override
  String get expSave => 'Save';

  @override
  String get expDelete => 'Delete';

  @override
  String get expTabExpenses => 'Expenses';

  @override
  String get expTabBalances => 'Settle up';

  @override
  String get expEmpty => 'No expenses yet. Add the first one.';

  @override
  String get expHoldToDelete => 'Tap to edit, hold to delete';

  @override
  String get expEditOnWeb =>
      'This split has details that can only be edited on the website.';

  @override
  String get expWhoPaysWhom => 'Who pays whom';

  @override
  String get expAllSettled => 'Everyone is settled up.';

  @override
  String get expMarkPaid => 'Mark as paid';

  @override
  String get expRecordTitle => 'Record this payment?';

  @override
  String get expPayments => 'Payments';

  @override
  String get expPending => 'Waiting for confirmation';

  @override
  String get expConfirmed => 'Confirmed';

  @override
  String get expRejected => 'Declined';

  @override
  String get expCancelled => 'Cancelled';

  @override
  String get expConfirm => 'Confirm received';

  @override
  String get expReject => 'Decline';

  @override
  String get expPeople => 'People sharing costs';

  @override
  String get expCompanion => 'No TripSense account';

  @override
  String get expAddCompanion => 'Add a companion';

  @override
  String get expCompanionHint => 'Their name';

  @override
  String get expFinalize => 'Close the books';

  @override
  String get expFinalizeBody => 'Expenses are locked until you reopen them.';

  @override
  String get expReopen => 'Reopen expenses';

  @override
  String get expReopenHint => 'Why are you reopening?';

  @override
  String get expFinalizedNote => 'Expenses are closed.';

  @override
  String get expTotal => 'Group spending';

  @override
  String get expYouAreEven => 'You are settled up';

  @override
  String get expFieldTitle => 'What was it for?';

  @override
  String get expFieldAmount => 'Amount';

  @override
  String get expFieldCategory => 'Category';

  @override
  String get expFieldPayer => 'Paid by';

  @override
  String get expFieldSplit => 'Split between';

  @override
  String get expSplitEven => 'Evenly';

  @override
  String get expSplitExact => 'Exact amounts';

  @override
  String get expNeedTitle => 'Say what the expense was for.';

  @override
  String get expNeedAmount => 'Enter an amount above 0.';

  @override
  String get expNeedPeople => 'Choose at least one person.';

  @override
  String get expExactMismatch => 'The amounts must add up to the total.';

  @override
  String get expCatFood => 'Food';

  @override
  String get expCatLodging => 'Lodging';

  @override
  String get expCatTransport => 'Transport';

  @override
  String get expCatTicket => 'Tickets';

  @override
  String get expCatShopping => 'Shopping';

  @override
  String get expCatOther => 'Other';

  @override
  String expPaidBy(String name) {
    return 'Paid by $name';
  }

  @override
  String expDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String expYouGetBack(String amount) {
    return 'You get back $amount';
  }

  @override
  String expYouOwe(String amount) {
    return 'You owe $amount';
  }

  @override
  String expOverBudget(String amount) {
    return 'Over budget by $amount';
  }

  @override
  String expBudgetLeft(String amount) {
    return '$amount left in the budget';
  }

  @override
  String get authOr => 'or';

  @override
  String get authContinueWithGoogle => 'Continue with Google';

  @override
  String get authContinueWithApple => 'Continue with Apple';

  @override
  String get authNoAccount => 'Don\'t have an account?';

  @override
  String get authRegisterTitle => 'Create account';

  @override
  String get authRegisterButton => 'Create account';

  @override
  String get authRegisterPasswordTitle => 'Create a password';

  @override
  String get authHaveAccount => 'Already have an account?';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authForgotSubtitle =>
      'Enter your email and we\'ll send you a 6-digit code.';

  @override
  String get authSendCode => 'Send code';

  @override
  String get authResetTitle => 'Reset password';

  @override
  String get authNewPassword => 'New password';

  @override
  String get authResetButton => 'Update password';

  @override
  String get errResetCode => 'That code is wrong or has expired.';

  @override
  String get authForgotUnavailable =>
      'This email is not registered, or the account signs in with Google.';

  @override
  String get exploreHeroTitle => 'Where to today?';

  @override
  String get exploreHeroSubtitle =>
      'Find places, food and stays for your next trip.';

  @override
  String get exploreSuggestedTitle => 'Picked for you';

  @override
  String get exploreAskAi => 'Ask AI';

  @override
  String get reviewReadMore => 'See more';

  @override
  String get authReenterCode => 'Enter the code again';

  @override
  String get authResetDone => 'Password updated. Please sign in.';

  @override
  String get authVerifyTitle => 'Verify your email';

  @override
  String authVerifySubtitle(String email) {
    return 'Enter the 6-digit code sent to $email.';
  }

  @override
  String get authOtpCode => '6-digit code';

  @override
  String get authVerifyButton => 'Verify';

  @override
  String get authResendCode => 'Resend code';

  @override
  String get authCodeSent => 'A new code has been sent.';

  @override
  String get authVerified => 'Email verified. Please sign in.';

  @override
  String get validationEmail => 'Enter a valid email address';

  @override
  String validationPasswordMin(int min) {
    return 'Password must be at least $min characters';
  }

  @override
  String get validationOtp => 'Enter the 6-digit code';

  @override
  String get onbEyebrow => 'Make TripSense yours';

  @override
  String onbProgress(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get onbSkip => 'Skip for now';

  @override
  String get onbFinish => 'Finish';

  @override
  String get onbSaving => 'Saving…';

  @override
  String get onbLoadRetry => 'We couldn\'t load your setup. Try again.';

  @override
  String get onbNameTitle => 'What should we call you?';

  @override
  String get onbNameHint => 'Your display name';

  @override
  String get onbHomeTitle => 'Where are you currently based?';

  @override
  String get onbHomeSubtitle =>
      'This helps us tailor itineraries and departure points for you.';

  @override
  String get onbHomeHint => 'Search or pick your home city…';

  @override
  String get onbVisitedTitle => 'Where have you traveled?';

  @override
  String get onbVisitedSubtitle =>
      'Select places you have visited so AI can suggest fresh experiences.';

  @override
  String get onbBucketTitle => 'Where is on your bucket list?';

  @override
  String get onbBucketSubtitle =>
      'Destinations you dream of visiting. We will tailor recommendations around them.';

  @override
  String get onbPlacesHint => 'Search or type another destination…';

  @override
  String onbPlacesAdd(String name) {
    return 'Add \"$name\"';
  }

  @override
  String get onbPlacesMax => 'Maximum 20 destinations per list.';

  @override
  String onbPlacesSelected(int count) {
    return '$count selected';
  }

  @override
  String get onbPartyTitle => 'Who do you usually travel with?';

  @override
  String get onbPartySubtitle =>
      'This helps tailor suggestions to your travel rhythm.';

  @override
  String get onbBudgetTitle =>
      'How much do you plan to spend per person each day?';

  @override
  String get onbBudgetSubtitle =>
      'Enter your daily budget per person in VND, then choose a spending level.';

  @override
  String get onbBudgetLabel => 'Budget (VND/person/day)';

  @override
  String get onbBudgetHint => 'E.g. 700.000';

  @override
  String get onbBudgetInvalid =>
      'Enter a whole amount from 1 to 1,000,000,000 VND.';

  @override
  String get onbStayTitle => 'Where do you like to stay?';

  @override
  String get onbStaySubtitle =>
      'Pick one or more stays that feel right for you.';

  @override
  String get onbFoodTitle => 'How do you like to eat when travelling?';

  @override
  String get onbFoodSubtitle =>
      'Pick the food experiences you would like to discover.';

  @override
  String get onbActivityTitle => 'What do you enjoy doing?';

  @override
  String get onbActivitySubtitle =>
      'Choose the experiences that make a weekend memorable.';

  @override
  String get onbCustomAddOther => 'Add other choice';

  @override
  String get onbCustomHint => 'Enter your choice…';

  @override
  String get onbCustomAdd => 'Add';

  @override
  String get onbCustomRemove => 'Remove choice';

  @override
  String get onbNoteTitle => 'Anything else TripSense should know about you?';

  @override
  String get onbNoteSubtitle =>
      'Share any dietary needs, unique habits or style notes so AI can personalize your trips.';

  @override
  String get onbNoteHint =>
      'E.g. I prefer slow travel, film photography, quiet cafés…';

  @override
  String onbNoteCount(int current, int max) {
    return '$current / $max characters';
  }

  @override
  String get onbTagPhoto => 'Photography & sightseeing';

  @override
  String get onbTagCafe => 'Aesthetic & cozy cafés';

  @override
  String get onbTagNature => 'Immersed in nature';

  @override
  String get onbTagBeach => 'Scenic beach walks';

  @override
  String get onbTagTrek => 'Adventure trekking';

  @override
  String get onbTagVegetarian => 'Vegetarian friendly';

  @override
  String get onbValidationFailed =>
      'The onboarding data is incomplete or invalid. Please check your budget and earlier steps.';

  @override
  String get optSolo => 'Solo';

  @override
  String get optCouple => 'As a couple';

  @override
  String get optFriends => 'With friends';

  @override
  String get optFamily => 'With family';

  @override
  String get optBudget => 'Budget-friendly';

  @override
  String get optMidRange => 'Mid-range';

  @override
  String get optPremium => 'Premium';

  @override
  String get optHotel => 'Hotel';

  @override
  String get optHomestay => 'Homestay';

  @override
  String get optResort => 'Resort';

  @override
  String get optHostel => 'Hostel';

  @override
  String get optLocalFood => 'Local food';

  @override
  String get optStreetFood => 'Street food';

  @override
  String get optFineDining => 'Fine dining';

  @override
  String get optCafe => 'Aesthetic cafés';

  @override
  String get optNature => 'Nature & Wildlife';

  @override
  String get optHiking => 'Hiking & Trekking';

  @override
  String get optCulture => 'Culture & History';

  @override
  String get optBeach => 'Scenic beach walks';

  @override
  String get optNightlife => 'Nightlife';

  @override
  String get navChat => 'Chat';

  @override
  String get navSaved => 'Saved';

  @override
  String onbProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get exploreSearchHint => 'Search places, food, cafés…';

  @override
  String get exploreClearSearch => 'Clear search';

  @override
  String get exploreTabForYou => 'For you';

  @override
  String get exploreTabFood => 'Food';

  @override
  String get exploreTabCafes => 'Cafés';

  @override
  String explorePlacesIn(String city) {
    return 'Places in $city';
  }

  @override
  String explorePlanTitle(String city) {
    return 'Plan a trip to $city';
  }

  @override
  String get explorePlanBody =>
      'Give the days and budget; TripSense lays out each day.';

  @override
  String get exploreTabStays => 'Stays';

  @override
  String get exploreTabAttractions => 'Attractions';

  @override
  String get exploreEmptyTitle => 'No places found';

  @override
  String get exploreEmptyHint => 'Try another keyword or destination.';

  @override
  String exploreSearchResults(String query) {
    return 'Results for \"$query\"';
  }

  @override
  String get exploreFallbackNote =>
      'Showing popular places while we personalize your feed.';

  @override
  String get exploreChooseDestination => 'Choose destination';

  @override
  String placeReviewsCount(int count) {
    return '($count)';
  }

  @override
  String placeOpenToday(String hours) {
    return 'Today: $hours';
  }

  @override
  String get placeAbout => 'About';

  @override
  String get placeHours => 'Opening hours';

  @override
  String get placeContact => 'Contact';

  @override
  String get placeReviews => 'Reviews from other sources';

  @override
  String get placeAddress => 'Address';

  @override
  String get placeNoPhoto => 'No photo yet';

  @override
  String get placeBack => 'Back';

  @override
  String get commonSave => 'Save';

  @override
  String get commonCreate => 'Create';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get savedTitle => 'Saved places';

  @override
  String get savedDescription => 'All the places you saved for later.';

  @override
  String get savedEmptyTitle => 'No saved places yet';

  @override
  String get savedEmptyHint => 'Save places from Explore to find them here.';

  @override
  String get savedAll => 'All';

  @override
  String get savedManageCollections => 'Manage collections';

  @override
  String get savedLoadMoreFailed => 'Could not load more places.';

  @override
  String get saveButtonSave => 'Save place';

  @override
  String get saveButtonSaved => 'Saved. Edit collections';

  @override
  String get saveToCollection => 'Save to collection';

  @override
  String get collectionsTitle => 'Collections';

  @override
  String get collectionsDescription =>
      'Organize saved places into collections.';

  @override
  String get collectionCreate => 'Create collection';

  @override
  String get collectionRename => 'Rename collection';

  @override
  String get collectionDelete => 'Delete collection';

  @override
  String get collectionDeleteHint =>
      'The collection will be deleted. Saved places remain available in other collections.';

  @override
  String get collectionNameHint => 'New collection name';

  @override
  String get savedExploreAction => 'Explore places';

  @override
  String get savedCollectionEmptyTitle => 'No places in this collection yet';

  @override
  String get savedCollectionEmptyHint =>
      'Tap the heart on a place, then pick this collection.';

  @override
  String get collectionNameExample => 'For example: Da Lat coffee shops';

  @override
  String get collectionsEmptyTitle => 'No collections yet';

  @override
  String get collectionsEmptyHint =>
      'Create a collection to organize places you want to remember.';

  @override
  String collectionPlacesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
    );
    return '$_temp0';
  }

  @override
  String get exploreShowMap => 'Map';

  @override
  String get exploreShowList => 'List';

  @override
  String get placeLocation => 'Location';

  @override
  String get tripsTitle => 'Your trips';

  @override
  String get tripsDescription => 'Plan, share and follow every journey.';

  @override
  String get tripsEmptyTitle => 'No trips yet';

  @override
  String get tripsEmptyHint => 'Create your first trip to start planning.';

  @override
  String get tripsLoadMoreFailed => 'Could not load more trips.';

  @override
  String get tripCreate => 'Plan a trip';

  @override
  String get tripCreateTitle => 'New trip';

  @override
  String get tripCreateSubmit => 'Create trip';

  @override
  String get tripFieldName => 'Trip name';

  @override
  String get tripFieldDestination => 'Destination';

  @override
  String get tripFieldStart => 'Start date';

  @override
  String get tripFieldEnd => 'End date';

  @override
  String get tripFieldTravelers => 'Travelers';

  @override
  String get tripFieldBudget => 'Budget (VND)';

  @override
  String get tripFieldNotes => 'Notes';

  @override
  String get tripPickDate => 'Pick a date';

  @override
  String get tripDatesInvalid =>
      'The end date must be on or after the start date.';

  @override
  String get tripNumberInvalid => 'Enter a valid number.';

  @override
  String tripDaysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get tripStatusDraft => 'Draft';

  @override
  String get tripStatusUpcoming => 'Upcoming';

  @override
  String get tripStatusOngoing => 'Ongoing';

  @override
  String get tripStatusCompleted => 'Completed';

  @override
  String get tripStatusCancelled => 'Cancelled';

  @override
  String get tripStatusArchived => 'Archived';

  @override
  String get tripItinerary => 'Itinerary';

  @override
  String tripDayLabel(int number) {
    return 'Day $number';
  }

  @override
  String get tripDayEmpty => 'Nothing planned for this day.';

  @override
  String get tripAddStop => 'Add stop';

  @override
  String get tripAddItem => 'Add to this day';

  @override
  String get tripItemTitle => 'What are you doing?';

  @override
  String get tripItemStart => 'Start time';

  @override
  String get tripItemEnd => 'End time';

  @override
  String get tripItemNotes => 'Notes';

  @override
  String get tripItemTypePlace => 'Place';

  @override
  String get tripItemTypeMeal => 'Meal';

  @override
  String get tripItemTypeHotel => 'Hotel';

  @override
  String get tripItemTypeFlight => 'Flight';

  @override
  String get tripItemTypeTransfer => 'Transfer';

  @override
  String get tripItemTypeActivity => 'Activity';

  @override
  String get tripItemTypeNote => 'Note';

  @override
  String get tripItemMarkDone => 'Mark as done';

  @override
  String get tripItemMarkPlanned => 'Mark as planned';

  @override
  String get tripItemSkip => 'Skip';

  @override
  String get tripItemDelete => 'Remove from itinerary';

  @override
  String get tripItemDeleteHint => 'This item will be removed from the day.';

  @override
  String get tripReadOnly => 'You can view this trip but not edit it.';

  @override
  String get tripCancelTrip => 'Cancel trip';

  @override
  String get tripConfirmTrip => 'Confirm trip';

  @override
  String get tripDelete => 'Delete trip';

  @override
  String get tripDeleteHint =>
      'The trip and its itinerary will be deleted for everyone.';

  @override
  String get tripMembers => 'Travelers & invitations';

  @override
  String get tripInvite => 'Invite';

  @override
  String get tripInviteEmail => 'Email address';

  @override
  String get tripInviteSent => 'Invitation sent.';

  @override
  String get tripRoleOwner => 'Owner';

  @override
  String get tripRoleEditor => 'Editor';

  @override
  String get tripRoleViewer => 'Viewer';

  @override
  String get tripMemberRemove => 'Remove from trip';

  @override
  String get tripLeave => 'Leave trip';

  @override
  String get tripLeaveHint => 'You will lose access to this trip.';

  @override
  String get tripPendingInvites => 'Pending invitations';

  @override
  String tripInvitationsBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trip invitations',
      one: '1 trip invitation',
    );
    return '$_temp0';
  }

  @override
  String tripInvitationFrom(String trip, String role) {
    return '$trip, as $role';
  }

  @override
  String get tripInvitationAccept => 'Accept';

  @override
  String get tripInvitationDecline => 'Decline';

  @override
  String get tripJoinTitle => 'Join a trip';

  @override
  String get tripJoinInvalid =>
      'This invitation link is invalid or has expired.';

  @override
  String get navSettings => 'Settings';

  @override
  String get profileEdit => 'Edit profile';

  @override
  String get profileName => 'Display name';

  @override
  String get profileBio => 'Bio';

  @override
  String get profileLocation => 'Location';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get profileEmptyBio =>
      'Add a short bio so other travelers can get to know you.';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageVi => 'Tiếng Việt';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsChangePassword => 'Change password';

  @override
  String get settingsCurrentPassword => 'Current password';

  @override
  String get settingsNewPassword => 'New password';

  @override
  String get settingsPasswordChanged => 'Password updated';

  @override
  String get settingsPasswordWrong => 'Current password is incorrect';

  @override
  String get settingsNoPassword =>
      'This account has no password yet. Use “Forgot password” on the login screen to set one.';

  @override
  String get tripReorderHint => 'Hold and drag to reorder';

  @override
  String get tripReorderConflict =>
      'This day was changed elsewhere. The latest order has been loaded.';

  @override
  String get placeAddToTrip => 'Add to trip';

  @override
  String get placeChooseTrip => 'Choose a trip';

  @override
  String get placeNewTrip => 'Create a new trip';

  @override
  String get placeNoTrips => 'You have no trips yet.';

  @override
  String get placeInTrip => 'Already in this trip';

  @override
  String placeAddedToTrip(String trip) {
    return 'Added to $trip';
  }

  @override
  String placeRemovedFromTrip(String trip) {
    return 'Removed from $trip';
  }

  @override
  String get placeGallery => 'Photos';

  @override
  String get placeClose => 'Close';

  @override
  String get placeDirections => 'Directions';

  @override
  String get placeDirectionsFailed => 'Could not open the maps app.';

  @override
  String placeDistanceAway(String distance) {
    return '$distance away';
  }

  @override
  String get placeLocationOff => 'Turn on location to see distances.';

  @override
  String get exploreLoadMore => 'Load more';

  @override
  String get savedSearchHint => 'Search saved places';

  @override
  String get savedSearchEmpty => 'No saved place matches your search.';

  @override
  String get profileChangeAvatar => 'Change avatar';

  @override
  String get profileChangeCover => 'Change cover';

  @override
  String get profileUploadFailed =>
      'Could not upload the image. Please try again.';

  @override
  String get profileSocialLinks => 'Social links';

  @override
  String get profileFacebook => 'Facebook link';

  @override
  String get profileInstagram => 'Instagram link';

  @override
  String get profileSocialInvalid => 'Enter a valid https link.';

  @override
  String get settingsLogoutAll => 'Sign out of all devices';

  @override
  String get settingsLogoutAllHint =>
      'You will be signed out everywhere, including this device.';

  @override
  String get settingsSupport => 'Help & support';

  @override
  String get supportTitle => 'Help & support';

  @override
  String get supportFaqTitle => 'Frequently asked questions';

  @override
  String get supportFaq1Q => 'How do I plan a trip?';

  @override
  String get supportFaq1A =>
      'Open the Trips tab, tap \"Create trip\", pick a destination and dates, then add places to each day.';

  @override
  String get supportFaq2Q => 'How do I invite friends?';

  @override
  String get supportFaq2A =>
      'Open a trip, tap Members and send an invitation by email. You choose whether they can edit or only view.';

  @override
  String get supportFaq3Q => 'Why can’t I see distances?';

  @override
  String get supportFaq3A =>
      'Distances need location permission. Enable it in your phone settings and reopen the place.';

  @override
  String get supportContactTitle => 'Contact us';

  @override
  String get supportContactBody =>
      'Email support@tripsense.vn and we will reply within one business day.';

  @override
  String get calendarUpcoming => 'Coming up';

  @override
  String get calendarTitle => 'Calendar';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarPrevMonth => 'Previous month';

  @override
  String get calendarNextMonth => 'Next month';

  @override
  String get calendarTripsOnDay => 'Trips on this day';

  @override
  String get calendarPlansOnDay => 'Plans';

  @override
  String get calendarNothingToday => 'Nothing planned for this day.';

  @override
  String get calendarOpenCalendar => 'Calendar';

  @override
  String get calendarAllDay => 'All day';

  @override
  String get chatTitle => 'Messages';

  @override
  String get chatDescription =>
      'Talk to other travelers about trips and plans.';

  @override
  String get chatNew => 'New message';

  @override
  String get chatEmptyTitle => 'No conversations yet';

  @override
  String get chatEmptyHint => 'Start one with the button above.';

  @override
  String get chatRequests => 'Message requests';

  @override
  String chatRequestFrom(String name) {
    return '$name wants to message you';
  }

  @override
  String get chatAccept => 'Accept';

  @override
  String get chatDecline => 'Decline';

  @override
  String chatWaitingFor(String name) {
    return 'Waiting for $name to accept your message.';
  }

  @override
  String get chatDeclinedNotice => 'This conversation was declined.';

  @override
  String get chatComposerHint => 'Write a message';

  @override
  String get chatSend => 'Send';

  @override
  String get chatSending => 'Sending';

  @override
  String get chatFailed => 'Not sent. Tap to retry.';

  @override
  String get chatRead => 'Seen';

  @override
  String get chatDelivered => 'Delivered';

  @override
  String get chatOnline => 'Online';

  @override
  String get chatMute => 'Mute notifications';

  @override
  String get chatUnmute => 'Unmute notifications';

  @override
  String get chatBlock => 'Block';

  @override
  String get chatBlockTitle => 'Block this person?';

  @override
  String chatBlockBody(String name) {
    return '$name will no longer be able to message you.';
  }

  @override
  String get chatReport => 'Report';

  @override
  String get chatReportTitle => 'Report this conversation';

  @override
  String get chatReportHint => 'What happened?';

  @override
  String get chatReportSent => 'Report sent. Thank you.';

  @override
  String get chatYouPrefix => 'You:';

  @override
  String get chatBlockedUsers => 'Blocked people';

  @override
  String get chatNoBlocked => 'You have not blocked anyone.';

  @override
  String get chatUnblock => 'Unblock';

  @override
  String get chatSearchHint => 'Search people by name';

  @override
  String get chatSearchMin => 'Type at least 2 characters.';

  @override
  String get chatNoResults => 'No one found.';

  @override
  String get chatSharedTrip => 'Shared a trip';

  @override
  String get chatTripUnavailable => 'This trip is no longer available.';

  @override
  String get chatOffer => 'Reservation offer';

  @override
  String get chatYesterday => 'Yesterday';

  @override
  String get chatMessageDeleted => 'Message';

  @override
  String get chatPermissionHint =>
      'Messages stay private between you and the other person.';

  @override
  String get chatMenu => 'Conversation options';

  @override
  String get chatOpenFailed => 'Could not open the conversation. Try again.';

  @override
  String get chatActionFailed => 'Something went wrong. Try again.';

  @override
  String get notifTitle => 'Notifications';

  @override
  String get notifBell => 'Notifications';

  @override
  String get notifAll => 'All';

  @override
  String get notifFilterTrips => 'Trips';

  @override
  String get notifFilterHotels => 'Hotels';

  @override
  String get notifFilterChat => 'Messages';

  @override
  String get notifEmpty => 'You are all caught up.';

  @override
  String get notifMarkAllRead => 'Mark all as read';

  @override
  String get notifTripInvitationTitle => 'Trip invitation';

  @override
  String notifTripInvitationBody(String inviter, String trip) {
    return '$inviter invited you to collaborate on \"$trip\".';
  }

  @override
  String get notifSomeone => 'A member';

  @override
  String get notifNewTrip => 'a new trip';

  @override
  String get notifInvitationAccepted => 'You joined the trip.';

  @override
  String get notifInvitationDeclined => 'Invitation declined.';

  @override
  String get notifChatTitle => 'Unread messages';

  @override
  String notifChatBody(int conversations, int messages) {
    String _temp0 = intl.Intl.pluralLogic(
      conversations,
      locale: localeName,
      other: '$conversations conversations',
      one: '1 conversation',
    );
    String _temp1 = intl.Intl.pluralLogic(
      messages,
      locale: localeName,
      other: '$messages unread messages',
      one: '1 unread message',
    );
    return '$_temp0 with $_temp1.';
  }

  @override
  String get notifHotelDefault => 'Hotel booking update';

  @override
  String get notifHotelConfirmed => 'Booking confirmed';

  @override
  String get notifHotelCancelled => 'Booking cancelled';

  @override
  String get notifHotelExpired => 'Room hold expired';

  @override
  String get notifHotelCheckedIn => 'Checked in';

  @override
  String get notifHotelCheckedOut => 'Checked out';

  @override
  String get notifHotelDetails => 'Check your bookings for details.';

  @override
  String get notifOpenFailed =>
      'Could not update this notification. Try again.';

  @override
  String get plannerWelcomeTitle => 'Where to next?';

  @override
  String get plannerWelcomeHint =>
      'Tell me where, when and your budget. I will draft a day-by-day plan you can save as a trip.';

  @override
  String get plannerSuggestion1 => '3 days in Da Nang for two, mid budget';

  @override
  String get plannerSuggestion2 => 'Weekend food trip in Hanoi';

  @override
  String get plannerSuggestion3 => 'Family week in Phu Quoc';

  @override
  String get plannerInputHint => 'Describe your trip';

  @override
  String get plannerSend => 'Send';

  @override
  String get plannerStop => 'Stop';

  @override
  String get plannerHistory => 'Past plans';

  @override
  String get plannerNewChat => 'New plan';

  @override
  String get plannerHistoryEmpty =>
      'No plans yet. Ask for one and it will show up here.';

  @override
  String get plannerDeleteTitle => 'Delete this plan?';

  @override
  String get plannerDeleteBody =>
      'The conversation is removed. Trips you already created stay.';

  @override
  String get plannerDelete => 'Delete';

  @override
  String get plannerSaveChanges => 'Save changes';

  @override
  String plannerReplaceBody(String days) {
    return '$days of your trip will be replaced with this draft. Comments, reactions and costs recorded on those stops may be lost.';
  }

  @override
  String get plannerDraftNotSaved => 'Draft not saved to the trip yet';

  @override
  String get plannerSaved => 'Changes saved.';

  @override
  String get plannerPreview => 'View itinerary';

  @override
  String get plannerPreviewAsk => 'Ask AI to change it';

  @override
  String plannerPreviewSelected(int selected, int total) {
    return '$selected of $total stops selected';
  }

  @override
  String get plannerThinking => 'Thinking';

  @override
  String get plannerToolSearch => 'Searching places';

  @override
  String get plannerToolBrief => 'Noting your trip details';

  @override
  String get plannerToolProposal => 'Drafting your itinerary';

  @override
  String get plannerToolWeather => 'Checking the weather';

  @override
  String get plannerToolGeneric => 'Working on it';

  @override
  String get plannerReplyFailed => 'The reply was interrupted.';

  @override
  String get plannerRetry => 'Try again';

  @override
  String get plannerLoadFailed => 'Could not load this conversation.';

  @override
  String plannerProposalMeta(int days, int stops) {
    return '$days days, $stops stops';
  }

  @override
  String plannerDayTitle(int day, String theme) {
    return 'Day $day: $theme';
  }

  @override
  String get plannerProposalCreate => 'Create trip';

  @override
  String get plannerProposalAdd => 'Add to trip';

  @override
  String get plannerProposalApplied => 'Saved to your trip';

  @override
  String get plannerOpenTrip => 'Open trip';

  @override
  String get plannerPickStart => 'Pick the first day of the trip';

  @override
  String get plannerCreated => 'Trip created.';

  @override
  String get plannerAdded => 'Added to your trip.';

  @override
  String get plannerLinkedTrip => 'Linked to a trip';

  @override
  String get collectionDefaultName => 'Favorites';

  @override
  String saveQuickDone(String name) {
    return 'Saved to $name';
  }

  @override
  String get saveQuickChange => 'Change';

  @override
  String get tripsSubtitle => 'Plan, share and relive your journeys.';

  @override
  String get tripsNew => 'New trip';

  @override
  String get tripsFilterAll => 'All';

  @override
  String get tripsFilterOngoing => 'Ongoing';

  @override
  String get tripsFilterUpcoming => 'Upcoming';

  @override
  String get tripsFilterPast => 'Past';

  @override
  String get tripsEmptyBody =>
      'Create your first trip and start adding places.';

  @override
  String get tripsEmptyFilter => 'No trips in this section.';

  @override
  String tripsDays(int count) {
    return '$count days';
  }

  @override
  String tripsTravelers(int count) {
    return '$count travelers';
  }

  @override
  String get tripFormCreateTitle => 'New trip';

  @override
  String get tripFormEditTitle => 'Edit trip';

  @override
  String get tripFormName => 'Trip name';

  @override
  String get tripFormDestination => 'Destination';

  @override
  String get tripFormDates => 'Dates';

  @override
  String get tripFormPickDates => 'Choose dates';

  @override
  String get tripFormTravelers => 'Travelers';

  @override
  String get tripFormBudget => 'Budget (VND)';

  @override
  String get tripFormNotes => 'Notes';

  @override
  String get tripFormSave => 'Save trip';

  @override
  String get tripFormNameRequired => 'Enter a trip name.';

  @override
  String get tripFormDestinationRequired => 'Enter a destination.';

  @override
  String get tripFormDatesRequired => 'Choose the trip dates.';

  @override
  String get tripFormTooLong => 'A trip can last at most 30 days.';

  @override
  String get tripDetailEdit => 'Edit trip';

  @override
  String get tripDetailMembers => 'Members';

  @override
  String get tripDetailBudget => 'Budget';

  @override
  String get tripDetailShare => 'Share itinerary';

  @override
  String get tripDetailShareCommunity => 'Share to community';

  @override
  String get tripDetailExport => 'Export itinerary';

  @override
  String get tripDetailDelete => 'Delete trip';

  @override
  String get tripDetailLeave => 'Leave trip';

  @override
  String get tripDetailDeleteTitle => 'Delete this trip?';

  @override
  String get tripDetailDeleteBody =>
      'The trip and its itinerary will be removed.';

  @override
  String get tripDetailLeaveTitle => 'Leave this trip?';

  @override
  String get tripDetailLeaveBody => 'You will lose access to this itinerary.';

  @override
  String get tripDetailDeleted => 'Trip deleted.';

  @override
  String tripDetailDay(int number) {
    return 'Day $number';
  }

  @override
  String get tripDetailNoItems => 'Nothing planned for this day.';

  @override
  String get tripDetailAddItem => 'Add to this day';

  @override
  String get tripDetailReadOnly => 'You can view this trip but not edit it.';

  @override
  String tripDetailItems(int count) {
    return '$count items';
  }

  @override
  String get tripDetailMoveUp => 'Move up';

  @override
  String get tripDetailMoveDown => 'Move down';

  @override
  String get tripDetailOpenMap => 'Open in maps';

  @override
  String get itemTypePlace => 'Place';

  @override
  String get itemTypeMeal => 'Meal';

  @override
  String get itemTypeHotel => 'Stay';

  @override
  String get itemTypeFlight => 'Flight';

  @override
  String get itemTypeTransfer => 'Transfer';

  @override
  String get itemTypeActivity => 'Activity';

  @override
  String get itemTypeNote => 'Note';

  @override
  String get itemStatusPlanned => 'Planned';

  @override
  String get itemStatusDone => 'Done';

  @override
  String get itemStatusSkipped => 'Skipped';

  @override
  String get itemStatusCancelled => 'Cancelled';

  @override
  String get itemFormAddTitle => 'Add to itinerary';

  @override
  String get itemFormEditTitle => 'Edit item';

  @override
  String get itemFormType => 'Type';

  @override
  String get itemFormTitle => 'Title';

  @override
  String get itemFormTitleRequired => 'Enter a title.';

  @override
  String get itemFormStart => 'Start';

  @override
  String get itemFormEnd => 'End';

  @override
  String get itemFormNotes => 'Notes';

  @override
  String get itemFormStatus => 'Status';

  @override
  String get itemFormPickPlace => 'Search a place (optional)';

  @override
  String get itemFormTimeOrder => 'End time must be after start time.';

  @override
  String get itemFormSave => 'Save';

  @override
  String get itemFormDelete => 'Delete item';

  @override
  String get itemFormNoTime => 'Not set';

  @override
  String get placePickerHint => 'Search places in Da Nang, Hue, Hoi An';

  @override
  String get placePickerEmpty => 'No places found.';

  @override
  String get tripConflict =>
      'Someone else changed this trip. Refreshed with the latest version.';

  @override
  String get membersTitle => 'Members';

  @override
  String get membersInvite => 'Invite by email';

  @override
  String get membersInviteEmail => 'Email address';

  @override
  String get membersInviteMessage => 'Message (optional)';

  @override
  String get membersInviteSend => 'Send invitation';

  @override
  String get membersInviteSent => 'Invitation sent.';

  @override
  String get membersPending => 'Pending invitations';

  @override
  String get membersRoleOwner => 'Owner';

  @override
  String get membersRoleEditor => 'Editor';

  @override
  String get membersRoleViewer => 'Viewer';

  @override
  String get membersRemove => 'Remove';

  @override
  String get membersRemoveTitle => 'Remove this member?';

  @override
  String get membersYou => 'You';

  @override
  String get membersInvalidEmail => 'Enter a valid email address.';

  @override
  String get invitesBannerTitle => 'You have trip invitations';

  @override
  String invitesFrom(String name, String role) {
    return '$name invited you as $role';
  }

  @override
  String get invitesAccept => 'Accept';

  @override
  String get invitesDecline => 'Decline';

  @override
  String get invitesAccepted => 'You joined the trip.';

  @override
  String get invitesDeclined => 'Invitation declined.';

  @override
  String get joinTitle => 'Join a trip';

  @override
  String get joinInvitedTo => 'You are invited to';

  @override
  String joinAsRole(String role) {
    return 'as $role';
  }

  @override
  String get joinNotPending => 'This invitation is no longer valid.';

  @override
  String get joinMissingToken => 'The invitation link is incomplete.';

  @override
  String get budgetTitle => 'Trip budget';

  @override
  String get budgetTotal => 'Total budget';

  @override
  String get budgetPerDay => 'Per day';

  @override
  String get budgetPerPerson => 'Per person';

  @override
  String get budgetNotSet => 'No budget set yet. Edit the trip to add one.';

  @override
  String get budgetEdit => 'Set budget';

  @override
  String get calendarNoTrips => 'No trips on this day.';

  @override
  String exportHeader(String destination, String name) {
    return '$name, $destination';
  }

  @override
  String exportDay(String date, int number) {
    return 'Day $number ($date)';
  }

  @override
  String get exportEmpty => 'Nothing planned';

  @override
  String get reviewNone => 'No traveler reviews yet';

  @override
  String reviewCount(int count) {
    return '$count reviews';
  }

  @override
  String get reviewWrite => 'Write a review';

  @override
  String get reviewEdit => 'Edit review';

  @override
  String get reviewDelete => 'Delete review';

  @override
  String get reviewDeleteTitle => 'Delete your review?';

  @override
  String get reviewHint => 'Share your experience (at least 10 characters)';

  @override
  String get reviewTooShort => 'Please write at least 10 characters.';

  @override
  String get reviewSubmit => 'Submit review';

  @override
  String get reviewUnavailable => 'Traveler reviews are unavailable right now.';

  @override
  String get placeCommunityReviews => 'Traveler reviews';

  @override
  String get placeNearby => 'Nearby places';

  @override
  String get placeShare => 'Share';

  @override
  String get placeCall => 'Call';

  @override
  String get placeWebsite => 'Website';

  @override
  String placePhotoCount(String current, String total) {
    return '$current / $total';
  }

  @override
  String get addToTripTitle => 'Add to a trip';

  @override
  String get addToTripPickDay => 'Choose a day';

  @override
  String get addToTripNoTrips => 'Create a trip first, then add places to it.';

  @override
  String get addToTripDone => 'Added to your itinerary.';

  @override
  String addToTripConfirm(String day) {
    return 'Add to $day';
  }

  @override
  String get locationDenied =>
      'Location permission is needed to show nearby places.';

  @override
  String get locationUnavailable => 'Could not get your location.';

  @override
  String get exploreNearMe => 'Near me';

  @override
  String get exploreRecent => 'Recent searches';

  @override
  String get exploreClearRecent => 'Clear';

  @override
  String get exploreMoreInSection => 'More places';

  @override
  String get savedNoMatch => 'No saved places match your search.';

  @override
  String get aiTitle => 'AI Planner';

  @override
  String get aiSubtitle => 'Ask TripSense to plan your next trip.';

  @override
  String get aiNewChat => 'New chat';

  @override
  String get aiChatDefaultTitle => 'New conversation';

  @override
  String get aiEmptyHistory => 'No conversations yet. Start one below.';

  @override
  String get aiRecent => 'Recent conversations';

  @override
  String get aiQuickPrompts => 'Try asking';

  @override
  String get aiPromptDanang => 'Plan a 3 day trip in Da Nang';

  @override
  String get aiPromptHoian => 'Best street food in Hoi An';

  @override
  String get aiPromptHue => 'A relaxed weekend in Hue';

  @override
  String get aiPromptBudget => 'Budget trip for 2 people';

  @override
  String get aiInputHint => 'Ask about places, plans, budget…';

  @override
  String get aiSend => 'Send';

  @override
  String get aiStop => 'Stop';

  @override
  String get aiThinking => 'Thinking…';

  @override
  String get aiRename => 'Rename';

  @override
  String get aiRenameTitle => 'Rename conversation';

  @override
  String get aiDelete => 'Delete';

  @override
  String get aiDeleteTitle => 'Delete this conversation?';

  @override
  String get aiProposalTitle => 'Itinerary draft';

  @override
  String get aiProposalCreate => 'Save as a trip';

  @override
  String get aiProposalAdd => 'Add to linked trip';

  @override
  String get aiProposalApplied => 'Saved to your trips';

  @override
  String get aiProposalOpenTrip => 'Open trip';

  @override
  String aiProposalCreated(String name) {
    return 'Trip created: $name';
  }

  @override
  String get aiLinkedTrip => 'Linked to a trip';

  @override
  String get aiPlacesAdd => 'View';

  @override
  String get aiLinkTrip => 'Link to a trip';

  @override
  String get communityTitle => 'Community';

  @override
  String get communitySubtitle =>
      'Stories and itineraries from fellow travelers.';

  @override
  String get communityFilterAll => 'All';

  @override
  String get communityFilterPosts => 'Posts';

  @override
  String get communityFilterTrips => 'Shared trips';

  @override
  String get communityEmpty => 'No posts yet. Be the first to share!';

  @override
  String get communityNewPost => 'New post';

  @override
  String get communitySaved => 'Saved posts';

  @override
  String get communityTrending => 'Trending destinations';

  @override
  String get communityCreators => 'Suggested creators';

  @override
  String communityShares(int count) {
    return '$count shares';
  }

  @override
  String communityFollowers(int count) {
    return '$count followers';
  }

  @override
  String get communityFollow => 'Follow';

  @override
  String get communityFollowing => 'Following';

  @override
  String get postLike => 'Like';

  @override
  String get postComment => 'Comment';

  @override
  String get postSave => 'Save';

  @override
  String get postDelete => 'Delete post';

  @override
  String get postDeleteTitle => 'Delete this post?';

  @override
  String get postReport => 'Report';

  @override
  String get postReportTitle => 'Why are you reporting this?';

  @override
  String get postReportSent => 'Thanks, we will review it.';

  @override
  String get reportSpam => 'Spam';

  @override
  String get reportHarassment => 'Harassment';

  @override
  String get reportDangerous => 'Dangerous content';

  @override
  String get reportPrivacy => 'Privacy';

  @override
  String get reportMisinformation => 'Misinformation';

  @override
  String get reportOther => 'Other';

  @override
  String get postDetailTitle => 'Post';

  @override
  String get postSharedTrip => 'Shared trip';

  @override
  String postSharedTripMeta(String days, String items) {
    return '$days days, $items places';
  }

  @override
  String get postImportTrip => 'Import into my trips';

  @override
  String get postImportTitle => 'Import this trip';

  @override
  String postImportDone(String name) {
    return 'Trip imported: $name';
  }

  @override
  String get commentsTitle => 'Comments';

  @override
  String get commentsEmpty => 'No comments yet.';

  @override
  String get commentsHint => 'Write a comment…';

  @override
  String commentsReplyTo(String name) {
    return 'Replying to $name';
  }

  @override
  String get commentsReply => 'Reply';

  @override
  String get commentsSend => 'Post';

  @override
  String get composeTitle => 'Create post';

  @override
  String get composeHint => 'Share your trip story…';

  @override
  String get composeAddPhotos => 'Add photos';

  @override
  String composeMaxPhotos(int count) {
    return 'You can add up to $count photos.';
  }

  @override
  String get composePublish => 'Publish';

  @override
  String get composeEmpty => 'Write something or add a photo.';

  @override
  String get composeShareTripTitle => 'Share trip';

  @override
  String get composeCaption => 'Caption (optional)';

  @override
  String get composeVisibility => 'Who can see this';

  @override
  String get composeVisPublic => 'Public';

  @override
  String get composeVisUnlisted => 'Link only';

  @override
  String get composeVisPrivate => 'Only me';

  @override
  String get composeConsent => 'I agree to publish this itinerary snapshot.';

  @override
  String get composeSharePublish => 'Share trip';

  @override
  String get composePublished => 'Published.';

  @override
  String get userPostsTitle => 'Traveler';

  @override
  String get userPostsEmpty => 'No posts from this traveler yet.';

  @override
  String get chatTabAll => 'All';

  @override
  String get chatTabRequests => 'Requests';

  @override
  String get chatEmpty =>
      'No conversations yet. Search for a traveler to say hi.';

  @override
  String get chatMessageHint => 'Type a message…';

  @override
  String get chatSeen => 'Seen';

  @override
  String chatRequestBanner(String name) {
    return '$name wants to chat with you.';
  }

  @override
  String chatRequestPending(String name) {
    return 'Waiting for $name to accept your message.';
  }

  @override
  String get chatDeclined => 'This conversation was declined.';

  @override
  String get chatReported => 'Report sent.';

  @override
  String get chatOfferAccept => 'Accept offer';

  @override
  String get chatOfferDecline => 'Decline';

  @override
  String chatOfferStatus(String status) {
    return 'Status: $status';
  }

  @override
  String get chatOfferAccepted => 'Offer accepted.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmpty => 'You are all caught up.';

  @override
  String get notificationsMarkAll => 'Mark all as read';

  @override
  String get notificationsTripInvite => 'Trip invitation';

  @override
  String get notificationsChat => 'New messages';

  @override
  String notificationsChatBody(int count) {
    return '$count unread messages';
  }

  @override
  String get notificationsBooking => 'Booking update';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileNoBio => 'No bio yet.';

  @override
  String get profileTrips => 'My trips';

  @override
  String get profilePosts => 'My posts';

  @override
  String get profileNoTrips => 'No trips yet.';

  @override
  String get profileNoPosts => 'No posts yet.';

  @override
  String get profileSeeAll => 'See all';

  @override
  String get editProfileName => 'Display name';

  @override
  String get editProfileBio => 'Bio';

  @override
  String get editProfileLocation => 'Location';

  @override
  String get editProfileChangeAvatar => 'Change photo';

  @override
  String get editProfileChangeCover => 'Change cover';

  @override
  String get editProfileSave => 'Save changes';

  @override
  String get editProfileSaved => 'Profile updated.';

  @override
  String get editProfileNameRequired => 'Enter a display name.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguageSystem => 'Device language';

  @override
  String get settingsTheme => 'Appearance';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsPreferences => 'Travel preferences';

  @override
  String get settingsLogoutAllTitle => 'Sign out everywhere?';

  @override
  String get settingsLogoutAllBody =>
      'You will need to sign in again on every device.';

  @override
  String get settingsAbout => 'About';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get passwordCurrent => 'Current password';

  @override
  String get passwordNew => 'New password';

  @override
  String get passwordConfirm => 'Confirm new password';

  @override
  String get passwordMismatch => 'Passwords do not match.';

  @override
  String get passwordTooShort => 'Use at least 8 characters.';

  @override
  String get passwordRequired => 'Enter your current password.';

  @override
  String get passwordUpdated => 'Password updated.';

  @override
  String get passwordGoogleOnly =>
      'This account signs in with Google and has no password.';

  @override
  String get prefsTitle => 'Travel preferences';

  @override
  String get prefsIntro => 'These choices tune your recommendations.';

  @override
  String get prefsSave => 'Save preferences';

  @override
  String get prefsSaved => 'Preferences saved.';

  @override
  String get prefsTravelParty => 'Who do you travel with?';

  @override
  String get prefsBudget => 'Budget';

  @override
  String get prefsStay => 'Stay style';

  @override
  String get prefsFood => 'Food';

  @override
  String get prefsActivity => 'Activities';

  @override
  String get supportFaq => 'Frequently asked questions';

  @override
  String get supportFaq4Q => 'How do I change my language or theme?';

  @override
  String get supportFaq4A => 'Open Settings from the avatar menu.';

  @override
  String get supportContact => 'Contact us';

  @override
  String get supportEmail => 'Email support';

  @override
  String get supportTerms => 'Terms & privacy';

  @override
  String get supportCases => 'My support requests';

  @override
  String get reservationsTitle => 'Reservations';

  @override
  String get reservationsDiscover => 'Book services';

  @override
  String get reservationsTabHotels => 'Hotels';

  @override
  String get reservationsTabRestaurants => 'Dining';

  @override
  String get reservationsTabGuides => 'Guides';

  @override
  String get reservationsTabRentals => 'Rentals';

  @override
  String get reservationsEmpty => 'Nothing booked yet.';

  @override
  String get reservationsCancel => 'Cancel booking';

  @override
  String get reservationsCancelTitle => 'Cancel this booking?';

  @override
  String get reservationsCancelled => 'Cancelled.';

  @override
  String reservationsStatus(String status) {
    return 'Status: $status';
  }

  @override
  String get reservationsGetHelp => 'Get help';

  @override
  String get hotelsTitle => 'Find a stay';

  @override
  String get hotelsDestination => 'Destination';

  @override
  String get hotelsDates => 'Check-in / check-out';

  @override
  String get hotelsGuests => 'Guests';

  @override
  String get hotelsRooms => 'Rooms';

  @override
  String get hotelsSearch => 'Search stays';

  @override
  String get hotelsNone => 'No rooms available for these dates.';

  @override
  String hotelsNights(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nights',
      one: '1 night',
    );
    return '$_temp0';
  }

  @override
  String hotelsRoomsLeft(int count) {
    return '$count left';
  }

  @override
  String get hotelsBook => 'Book';

  @override
  String get hotelsConfirmTitle => 'Reserve this room?';

  @override
  String get hotelsConfirmBody =>
      'Your request goes to the hotel. After the hotel confirms, you pay at the property.';

  @override
  String get hotelsHoldCreated => 'Request sent to the hotel.';

  @override
  String get hotelBookingTitle => 'Booking';

  @override
  String hotelBookingHoldUntil(String time) {
    return 'Waiting for the hotel until $time';
  }

  @override
  String hotelBookingFreeCancel(String time) {
    return 'Free cancellation until $time';
  }

  @override
  String get hotelBookingTotal => 'Total';

  @override
  String get restaurantsTitle => 'Restaurants';

  @override
  String get restaurantsSearch => 'Search restaurants';

  @override
  String get restaurantsNone => 'No restaurants found.';

  @override
  String get restaurantMenu => 'Menu';

  @override
  String get restaurantReserve => 'Request a table';

  @override
  String get restaurantDate => 'Date';

  @override
  String get restaurantParty => 'Party size';

  @override
  String get restaurantNotes => 'Notes for the restaurant';

  @override
  String get restaurantPickSlot => 'Choose a time';

  @override
  String get restaurantNoSlots => 'No tables available on this day.';

  @override
  String get restaurantSend => 'Send request';

  @override
  String get restaurantSent =>
      'Request sent. The restaurant will confirm soon.';

  @override
  String get restaurantHours => 'Opening hours';

  @override
  String restaurantParties(int adults, int children) {
    return '$adults adults, $children children';
  }

  @override
  String get guidesMyRequests => 'My requests';

  @override
  String get guidesTitle => 'Local guides';

  @override
  String get guidesNone => 'No guides available yet.';

  @override
  String guidesExperience(int years) {
    return '$years years of experience';
  }

  @override
  String get guidesPackages => 'Packages';

  @override
  String get guidesRequest => 'Request this package';

  @override
  String get guidesPaused => 'Not accepting requests';

  @override
  String get guidesLanguages => 'Languages';

  @override
  String get inquiryTitle => 'Request a consultation';

  @override
  String get inquiryGoals => 'What would you like to experience?';

  @override
  String get inquiryGoalsRequired => 'Tell the guide what you need.';

  @override
  String get inquiryDates => 'Dates';

  @override
  String get inquiryAdults => 'Adults';

  @override
  String get inquiryChildren => 'Children';

  @override
  String get inquiryDuration => 'Duration (hours)';

  @override
  String get inquiryBudget => 'Budget (VND)';

  @override
  String get inquirySupport => 'Special requests';

  @override
  String get inquirySend => 'Send request';

  @override
  String get inquirySent => 'Request sent to the guide.';

  @override
  String get inquiryWithdraw => 'Withdraw request';

  @override
  String get inquiryDetailTitle => 'Consultation';

  @override
  String get inquiryMyTitle => 'My guide requests';

  @override
  String get rentalsTitle => 'Rentals';

  @override
  String get rentalsNone => 'No rental items available.';

  @override
  String rentalsPerDay(String price) {
    return '$price / day';
  }

  @override
  String rentalsDeposit(String price) {
    return 'Deposit $price';
  }

  @override
  String get rentalsBook => 'Rent';

  @override
  String get rentalsPickup => 'Pickup';

  @override
  String get rentalsReturn => 'Return';

  @override
  String get rentalsQuantity => 'Quantity';

  @override
  String get rentalsName => 'Your name';

  @override
  String get rentalsPhone => 'Phone number';

  @override
  String get rentalsNote => 'Note (optional)';

  @override
  String get rentalsSend => 'Confirm rental';

  @override
  String get rentalsBooked => 'Rental requested.';

  @override
  String get rentalsInvalid => 'Check the pickup and return times.';

  @override
  String get supportCasesTitle => 'Support requests';

  @override
  String get supportCasesNone => 'You have no support requests.';

  @override
  String get supportCaseNew => 'Describe the problem';

  @override
  String get supportCaseSend => 'Send to support';

  @override
  String get supportCaseSent => 'Support request sent.';

  @override
  String get supportCaseCatPayment => 'Payment or refund';

  @override
  String get supportCaseCatDates => 'Change dates or guests';

  @override
  String get supportCaseCatCheckIn => 'Check-in issue';

  @override
  String get supportCaseCatOther => 'Other';

  @override
  String get supportCaseRequired => 'Describe what happened.';

  @override
  String get inquiryBudgetMin => 'From (VND)';

  @override
  String get inquiryBudgetMax => 'To (VND)';

  @override
  String get aiGreeting => 'Where to next?';

  @override
  String get postEdit => 'Edit post';

  @override
  String get voucherAdd => 'Add a voucher';

  @override
  String get voucherRemove => 'Remove';

  @override
  String get voucherTitle => 'Available vouchers';

  @override
  String get voucherNone => 'No vouchers available right now.';

  @override
  String get voucherApplied => 'Voucher applied.';

  @override
  String get chatLoadEarlier => 'Load earlier messages';

  @override
  String get toolsTitle => 'Trip tools';

  @override
  String get toolsChecklist => 'Checklist';

  @override
  String get toolsIdeas => 'Ideas';

  @override
  String get toolsReminders => 'Reminders';

  @override
  String get toolsSafety => 'Safety';

  @override
  String get toolsOpen => 'Checklist, ideas & safety';

  @override
  String get checklistAdd => 'Add an item';

  @override
  String checklistProgress(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get checklistDocuments => 'Documents';

  @override
  String get checklistClothing => 'Clothing';

  @override
  String get checklistMedical => 'Health';

  @override
  String get checklistTodo => 'To do';

  @override
  String get checklistPreset1 => 'ID / passport';

  @override
  String get checklistPreset2 => 'Tickets and hotel confirmations';

  @override
  String get checklistPreset3 => 'Travel insurance';

  @override
  String get checklistPreset4 => 'Weather-appropriate clothes and swimwear';

  @override
  String get checklistPreset5 => 'Rain jacket or umbrella';

  @override
  String get checklistPreset6 => 'Sunscreen and insect repellent';

  @override
  String get checklistPreset7 => 'Basic medicine and first-aid kit';

  @override
  String get checklistPreset8 => 'Power bank and charger';

  @override
  String get checklistPreset9 => 'Switch off appliances at home';

  @override
  String get checklistPreset10 => 'Cash or QR payment ready';

  @override
  String get ideasAdd => 'Suggest an activity';

  @override
  String get ideasEmpty => 'No ideas yet. Suggest the first one.';

  @override
  String get ideasPin => 'Add to a day';

  @override
  String get ideasPinned => 'Added to your itinerary.';

  @override
  String get ideasDelete => 'Remove';

  @override
  String get remindersIntro =>
      'TripSense can\'t send reminders yet. Your choices are saved on this device for when it can.';

  @override
  String get commonUndo => 'Undo';

  @override
  String checklistRemoved(String item) {
    return 'Removed \"$item\"';
  }

  @override
  String get reminders1Day => '1 day before the trip';

  @override
  String get reminders3Days => '3 days before the trip';

  @override
  String get remindersActivity => '1 hour before each activity';

  @override
  String get safetyHotlines => 'Emergency numbers';

  @override
  String get safetyPolice => 'Police';

  @override
  String get safetyAmbulance => 'Ambulance';

  @override
  String get safetyFire => 'Fire and rescue';

  @override
  String get safetyTips => 'Safety tips';

  @override
  String get safetyTip1Title => 'Keep documents safe';

  @override
  String get safetyTip1Body =>
      'Leave originals in the hotel safe and carry copies or photos.';

  @override
  String get safetyTip2Title => 'Getting around';

  @override
  String get safetyTip2Body =>
      'Prefer ride apps that show the plate number and the fare.';

  @override
  String get safetyTip3Title => 'Weather and sea';

  @override
  String get safetyTip3Body =>
      'Watch beach warning flags (red means no swimming) and storm forecasts.';

  @override
  String get tripDetailClone => 'Duplicate trip';

  @override
  String tripCloneNote(String name) {
    return 'Copy of \"$name\"';
  }

  @override
  String get tripCloneDone => 'Trip duplicated.';

  @override
  String get aiModel => 'AI model';

  @override
  String get briefTitle => 'Trip details';

  @override
  String get briefWhere => 'Where';

  @override
  String get briefWhen => 'When';

  @override
  String get briefWho => 'Who';

  @override
  String get briefBudget => 'Budget';

  @override
  String get briefBudgetFlexible => 'Flexible budget';

  @override
  String get briefEdit => 'Edit';

  @override
  String get rentalsStorePickup => 'Pick up at store';

  @override
  String get rentalsDelivery => 'Delivery';

  @override
  String get rentalsAddress => 'Delivery address';

  @override
  String rentalsDeliveryFee(String fee) {
    return 'Delivery fee $fee';
  }

  @override
  String get postVisibilityUpdated => 'Visibility updated.';

  @override
  String get guidesArea => 'Area';

  @override
  String get guidesTopic => 'Topic';

  @override
  String get exploreGreetingGuest => 'Welcome to TripSense';

  @override
  String get exploreHeadline => 'Where will you wander today?';

  @override
  String get commonBackHome => 'Back to Explore';

  @override
  String get hotelBookingAwaiting =>
      'Request sent. Waiting for the hotel to confirm.';

  @override
  String get hotelBookingConfirmed =>
      'The hotel confirmed your stay. You pay at the property.';

  @override
  String get hotelBookingPayAtHotel => 'Pay at the hotel';

  @override
  String get startupSignInInstead => 'Go to sign in';

  @override
  String get statusHeld => 'Waiting for confirmation';

  @override
  String get statusConfirmed => 'Confirmed';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusExpired => 'Expired';

  @override
  String get statusCheckedIn => 'Checked in';

  @override
  String get statusCheckedOut => 'Checked out';

  @override
  String get statusNoShow => 'No show';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusAccepted => 'Accepted';

  @override
  String get statusDeclined => 'Declined';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusPaid => 'Paid';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get statusWithdrawn => 'Withdrawn';

  @override
  String get statusInUse => 'In use';

  @override
  String get statusReturned => 'Returned';

  @override
  String get statusOpen => 'Open';

  @override
  String get statusAssigned => 'In progress';

  @override
  String get statusResolved => 'Resolved';

  @override
  String get tripEditTitle => 'Edit trip';

  @override
  String get tripItemEdit => 'Edit item';

  @override
  String get hotelsBanner => 'Send a request and pay at the property.';

  @override
  String get profileSectionAbout => 'About you';

  @override
  String get bookingFrom => 'From';

  @override
  String get bookingTo => 'To';

  @override
  String get tripToolsShort => 'Checklist';

  @override
  String get tripShareShort => 'Share';

  @override
  String tripStopsCount(int count) {
    return '$count stops';
  }

  @override
  String get plannerProposalDetails => 'See day by day';

  @override
  String get plannerReplyMore => 'Read the full reply';

  @override
  String get plannerReplyLess => 'Show less';

  @override
  String get liveTitle => 'Group location';

  @override
  String get liveYou => 'You';

  @override
  String get liveShare => 'Share my location';

  @override
  String get liveStop => 'Stop sharing';

  @override
  String liveSharingBar(int minutes) {
    return 'You are sharing your location, $minutes min left';
  }

  @override
  String get liveConsentTitle => 'Share your location with this trip?';

  @override
  String get liveConsentWho => 'Only members of this trip can see it.';

  @override
  String get liveConsentDuration =>
      'Sharing stops by itself after the time you choose.';

  @override
  String get liveConsentNoHistory =>
      'Your route is not saved. Only your latest position is kept, for a few seconds.';

  @override
  String get liveConsentProvider =>
      'To work out travel time, positions are sent to our map provider without names.';

  @override
  String get liveDurationLabel => 'Sharing time';

  @override
  String liveDurationOption(int minutes) {
    return '$minutes min';
  }

  @override
  String get liveStart => 'Start sharing';

  @override
  String get livePermissionDenied =>
      'Location access was not allowed. Allow it to share.';

  @override
  String get livePermissionForever =>
      'Location access is blocked. Turn it on in your phone\'s settings.';

  @override
  String get liveServiceOff =>
      'Location is switched off. Turn it on and try again.';

  @override
  String get liveListTitle => 'Who is sharing';

  @override
  String get liveEmpty => 'No one is sharing right now.';

  @override
  String liveMoving(int speed) {
    return 'Moving ~$speed km/h';
  }

  @override
  String get liveStill => 'Standing still';

  @override
  String liveAgoSeconds(int seconds) {
    return '$seconds s ago';
  }

  @override
  String get liveLostSignal => 'Signal lost';

  @override
  String get liveArrived => 'Arrived';

  @override
  String get liveCloser => 'Getting closer';

  @override
  String get liveFarther => 'Moving away';

  @override
  String get liveEstimate => 'estimate';

  @override
  String get livePlantFlag => 'Plant a meeting flag';

  @override
  String get livePickHint => 'Tap the map to choose the spot.';

  @override
  String get liveUseMyLocation => 'Use my location';

  @override
  String get liveFlagLabelHint => 'Name the spot (optional)';

  @override
  String get liveTravelModeLabel => 'How will people get there?';

  @override
  String get liveWalk => 'On foot';

  @override
  String get liveMoto => 'Motorbike';

  @override
  String get liveCar => 'Car';

  @override
  String liveSendFlag(int count) {
    return 'Send to $count members';
  }

  @override
  String get liveRemoveFlag => 'Remove flag';

  @override
  String get liveFollowMe => 'Follow my location';

  @override
  String get liveRoutesHide => 'Hide my route';

  @override
  String get liveRoutesShow => 'Show my route';

  @override
  String get liveFitAll => 'See everyone';

  @override
  String get liveDaysAll => 'All days';

  @override
  String get liveDaysHidden => 'Hide places';

  @override
  String liveNoPosition(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places have no position',
      one: '1 place has no position',
    );
    return '$_temp0';
  }

  @override
  String liveRoutesPending(String names) {
    return 'No road route yet for $names. Trying again.';
  }

  @override
  String get liveSearchClear => 'Clear search';

  @override
  String get liveSearchEmpty => 'No matching address found.';

  @override
  String get liveSearchError =>
      'Could not search addresses right now. You can still tap the map to choose a point.';

  @override
  String get liveSearchHint => 'Type at least 3 characters.';

  @override
  String get liveSearchLabel => 'Find an address';

  @override
  String get liveSearchLoading => 'Searching…';

  @override
  String liveSearchPicked(String address) {
    return 'Selected: $address';
  }

  @override
  String get liveSearchPlaceholder => 'House number, street or place';

  @override
  String get liveSearchResolveError =>
      'Could not get the location of this address. Try another one.';

  @override
  String liveFlagBanner(String name) {
    return '$name planted a meeting flag';
  }

  @override
  String liveFlagBannerNamed(String name, String place) {
    return '$name planted a meeting flag at $place';
  }

  @override
  String get liveViewFlag => 'View on map';

  @override
  String get liveDismiss => 'Dismiss';

  @override
  String get liveLoadError => 'Could not load the group map.';

  @override
  String get liveDisabled => 'Group location is not available right now.';

  @override
  String get liveFlagSent => 'Flag sent to the group.';

  @override
  String get liveFlagRemoved => 'Flag removed.';

  @override
  String get liveSharingStarted => 'You are sharing your location.';

  @override
  String get liveSharingStopped => 'Sharing stopped.';

  @override
  String liveAskGoing(String name, String place) {
    return '$name planted a flag at $place. Are you going there?';
  }

  @override
  String liveAskGoingNoPlace(String name) {
    return '$name planted a meeting flag. Are you going there?';
  }

  @override
  String get liveAnswerShareToRoute =>
      'You are going. Share your location to see your route.';

  @override
  String get liveAnswerYes => 'Go there';

  @override
  String get liveAnswerNo => 'No';

  @override
  String get liveAnswerGoing => 'You are going.';

  @override
  String get liveAnswerDeclined => 'You are not going.';

  @override
  String get liveStopGoing => 'You are going. Tap to cancel';

  @override
  String get liveStartGoing => 'You are not going. Tap to join';

  @override
  String get liveMemberGoing => 'Going to the flag';

  @override
  String get liveMemberDeclined => 'Not going';

  @override
  String get liveMemberPending => 'No answer yet';

  @override
  String get liveFlagTitle => 'Meeting flag';

  @override
  String liveFlagBy(String name) {
    return 'Planted by $name';
  }

  @override
  String get liveMinUnit => 'min';

  @override
  String get liveHourUnit => 'h';

  @override
  String get liveRetry => 'Try again';

  @override
  String get liveMemberFallback => 'Member';

  @override
  String get placeShowMore => 'Read more';

  @override
  String get placeShowLess => 'Show less';

  @override
  String get rentalsSearch => 'Search bikes and gear';

  @override
  String get accountViewProfile => 'View your profile';

  @override
  String get exploreExploring => 'Exploring';

  @override
  String tripStartsIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'In $days days',
      one: 'Starts tomorrow',
      zero: 'Starts today',
    );
    return '$_temp0';
  }

  @override
  String get tripUnderway => 'Happening now';

  @override
  String get tripNameRequired => 'Enter a trip name';

  @override
  String get tripDestinationRequired => 'Enter a destination';

  @override
  String get tripDatesRequired => 'Pick a start and an end date';

  @override
  String get exploreSearchEmpty => 'Type a place, dish or cafe name.';

  @override
  String get guideInquiriesEmpty => 'You haven\'t sent any requests yet.';

  @override
  String get guideInquiriesBrowse => 'Browse guides';

  @override
  String get authVerifySubtitleNoEmail =>
      'Enter the 6-digit code from your email.';

  @override
  String get restaurantNeedTime => 'Pick a time to send your request.';

  @override
  String get budgetNote =>
      'Split from the total by the trip\'s days and travelers.';

  @override
  String get budgetChange => 'Edit budget';

  @override
  String get communityBack => 'Back to Community';

  @override
  String get validationEmailRequired => 'Enter your email';

  @override
  String get validationPasswordRequired => 'Enter your password';

  @override
  String get validationNameRequired => 'Enter a display name';

  @override
  String get validationItemTitleRequired => 'Enter what you will do';

  @override
  String get commonAdd => 'Add';

  @override
  String get supportCaseHint => 'What happened?';

  @override
  String get prefsEdit => 'Edit';

  @override
  String get prefsParty => 'Travels with';

  @override
  String get profileMyPosts => 'Your posts';

  @override
  String get profileStatTrips => 'Trips';

  @override
  String get profileStatPosts => 'Posts';

  @override
  String get profileStatSaved => 'Saved';

  @override
  String get budgetAdd => 'Add a budget';

  @override
  String get plannerFieldWhere => 'Destination';

  @override
  String get statusSubmitted => 'Sent';

  @override
  String get introTagline => 'Your trip starts here';

  @override
  String get plannerGreeting => 'Where do you want to go today?';

  @override
  String plannerGreetingName(String name) {
    return 'Where do you want to go today, $name?';
  }

  @override
  String get plannerGreetingBody =>
      'Describe the trip you want, or pick a few details below.';

  @override
  String get plannerPillDays => 'When';

  @override
  String get plannerPillWho => 'Who with';

  @override
  String plannerPromptPlace(String place) {
    return 'Plan a trip to $place.';
  }

  @override
  String plannerPromptDays(int days) {
    return 'The trip lasts $days days.';
  }

  @override
  String get statusRequested => 'Awaiting confirmation';

  @override
  String get statusInProgress => 'In progress';

  @override
  String get statusClosed => 'Closed';

  @override
  String get errCodeWrong =>
      'That code isn\'t right. Check the code in your newest email.';

  @override
  String get errCodeExpired =>
      'That code has expired. Tap resend to get a new one.';

  @override
  String get errCodeTooManyTries =>
      'Too many wrong tries. Tap resend to get a new code.';

  @override
  String get errEmailAlreadyVerified =>
      'This email is already verified. You can sign in.';

  @override
  String get errEmailTaken =>
      'This email already has an account. Sign in instead.';

  @override
  String get formDiscardTitle => 'Discard what you entered?';

  @override
  String get formDiscard => 'Discard';

  @override
  String get formKeepEditing => 'Keep editing';

  @override
  String chatDeclineTitle(String name) {
    return 'Decline messages from $name?';
  }

  @override
  String get liveOpenSettings => 'Open Settings';

  @override
  String get rentalsNameNeeded => 'Enter the name of the person renting.';

  @override
  String get rentalsPhoneInvalid =>
      'Enter a phone number the rental company can reach you on.';

  @override
  String get rentalsAddressNeeded => 'Enter the delivery address.';

  @override
  String get tripTravelersInvalid => 'Enter 1 to 100 people';

  @override
  String get errTripDatesHaveStops =>
      'There are stops on the days you\'re removing. Delete those stops first, then change the dates.';

  @override
  String get composeWarningDatesHidden =>
      'This trip hasn\'t ended, so exact dates and times will be hidden.';

  @override
  String get composeWarningPrivateRemoved =>
      'Private details from the itinerary won\'t appear in the post.';

  @override
  String get tripItemTimeInvalid => 'The end time must be after the start time';

  @override
  String get tripJoinToTrips => 'Go to your trips';

  @override
  String authResendIn(int seconds) {
    return 'Resend code in ${seconds}s';
  }

  @override
  String get composeDiscardTitle => 'Discard this post?';

  @override
  String get composeDiscardBody =>
      'The text and photos you added won\'t be saved.';

  @override
  String get composeDiscard => 'Discard';

  @override
  String get composeKeepWriting => 'Keep writing';

  @override
  String tripMemberRemoveTitle(String name) {
    return 'Remove $name from this trip?';
  }

  @override
  String get tripMemberRemoveBody =>
      'They will no longer be able to see or edit the itinerary.';

  @override
  String get onbBudgetAmountNeeded => 'Enter an amount to continue';

  @override
  String get onbBudgetTierNeeded => 'Pick a spending level to continue';

  @override
  String reviewStarLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String pricePerHour(String price) {
    return '$price / hour';
  }

  @override
  String pricePerDay(String price) {
    return '$price / day';
  }

  @override
  String pricePerPerson(String price) {
    return '$price / person';
  }

  @override
  String pricePerGroup(String price) {
    return '$price / group';
  }

  @override
  String stepperDecrease(String label) {
    return 'Decrease $label';
  }

  @override
  String stepperIncrease(String label) {
    return 'Increase $label';
  }

  @override
  String get plannerFieldDays => 'How many days?';

  @override
  String get plannerFieldWho => 'Who\'s going?';

  @override
  String get plannerFieldBudget => 'Budget';

  @override
  String get plannerOptional => 'Optional';

  @override
  String get plannerOtherPlace => 'Somewhere else';

  @override
  String get plannerOtherPlaceField => 'Destination';

  @override
  String plannerDaysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get plannerWhoSolo => 'Solo';

  @override
  String get plannerWhoCouple => 'Couple';

  @override
  String get plannerWhoFamily => 'Family';

  @override
  String get plannerWhoFriends => 'Friends';

  @override
  String get plannerBudgetLow => 'Low';

  @override
  String get plannerBudgetMid => 'Mid-range';

  @override
  String get plannerBudgetHigh => 'Comfortable';

  @override
  String get plannerStartCta => 'Plan my trip';

  @override
  String get plannerStartPickFirst => 'Pick a destination to start';

  @override
  String plannerPrompt(int days, String place) {
    return 'Plan $days days in $place.';
  }

  @override
  String plannerPromptWho(String who) {
    return 'Travelling as: $who.';
  }

  @override
  String plannerPromptBudget(String budget) {
    return 'Budget: $budget.';
  }

  @override
  String get plannerRecent => 'Recent plans';

  @override
  String get plannerSeeAll => 'See all';

  @override
  String get plannerTryThese => 'Or try one of these';

  @override
  String get plannerBarUnsaved => 'Not saved as a trip yet';

  @override
  String get plannerViewDays => 'View day by day';

  @override
  String get plannerInputHintStart => 'Ask TripSense...';

  @override
  String get plannerInputHintPlan => 'What should change?';

  @override
  String get plannerJumpLatest => 'Jump to the latest message';

  @override
  String briefMissing(String fields) {
    return 'Still needed: $fields';
  }

  @override
  String get briefComplete => 'All details are in';

  @override
  String get briefStop => 'Stop this plan';

  @override
  String get briefStopBody =>
      'The trip details you entered will be dropped. The conversation is kept.';

  @override
  String get briefKeep => 'Keep';

  @override
  String get logoutConfirmTitle => 'Log out?';

  @override
  String get logoutConfirmBody =>
      'You\'ll need to sign in again to see your trips and plans.';

  @override
  String get plannerShowTabs => 'Switch page';

  @override
  String get plannerStarterTitle => 'Or try asking';

  @override
  String get plannerStarter1 => 'Plan 3 days in Da Nang for two people';

  @override
  String get plannerStarter2 => 'Suggest a day of good food around Da Nang';

  @override
  String get plannerStarter3 => 'A cheap weekend of beaches and coffee';

  @override
  String get reservationsBannerTitle => 'Everything you booked';

  @override
  String get reservationsBannerBody => 'Rooms, tables and rides you booked.';

  @override
  String get communityBannerTitle => 'Where did you just go?';

  @override
  String get communityBannerBody =>
      'Tell people about it, or share your itinerary.';

  @override
  String get hotelsBannerTitle => 'Find a place to sleep';

  @override
  String get calendarBannerTitle => 'Where you are, day by day';

  @override
  String get calendarBannerBody => 'Your trips and plans by date.';

  @override
  String get settingsBannerTitle => 'Make the app yours';

  @override
  String get settingsBannerBody => 'Theme, language and your account.';

  @override
  String get supportBannerTitle => 'How can we help?';

  @override
  String get supportBannerBody => 'Quick answers, or write to TripSense.';

  @override
  String get postItineraryTitle => 'Itinerary';

  @override
  String get postViewItinerary => 'View itinerary';

  @override
  String get postItineraryUnavailable =>
      'This post only has a summary. The author has not published the daily itinerary.';

  @override
  String get composePickTrip => 'Choose a trip to share';

  @override
  String get composeChangeTrip => 'Change trip';

  @override
  String get composeNoTrips =>
      'You have no trips yet. Create one in the Trips tab, then come back to share it.';

  @override
  String get composeItineraryPreview => 'People will see this itinerary';

  @override
  String get savedAllPlaces => 'All places';

  @override
  String get placeSavedIn => 'Saved in';

  @override
  String get placeSavedChange => 'Change';

  @override
  String get postItineraryPublish => 'Publish the daily itinerary';

  @override
  String get postItineraryUpdate => 'Update the shared itinerary';

  @override
  String get postItineraryConfirm => 'Agree and publish';

  @override
  String get composePhotoType =>
      'Only JPG, PNG, WebP or AVIF photos can be posted. The others were skipped.';

  @override
  String authSocialRejected(String provider) {
    return 'Could not sign in with $provider. Try again later, or sign in with your email.';
  }

  @override
  String get authSocialEmailTaken =>
      'This email already has a TripSense account. Sign in with your email and password.';
}
