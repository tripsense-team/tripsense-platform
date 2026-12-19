// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appName => 'TripSense';

  @override
  String get commonRetry => 'Thử lại';

  @override
  String get commonCancel => 'Hủy';

  @override
  String get commonContinue => 'Tiếp tục';

  @override
  String get commonBack => 'Quay lại';

  @override
  String get commonLogout => 'Đăng xuất';

  @override
  String get commonLoading => 'Đang tải…';

  @override
  String get commonEmpty => 'Chưa có nội dung';

  @override
  String get navExplore => 'Khám phá';

  @override
  String get navTrips => 'Chuyến đi';

  @override
  String get navAiPlanner => 'Kế hoạch';

  @override
  String get navCommunity => 'Cộng đồng';

  @override
  String get navProfile => 'Hồ sơ';

  @override
  String get comingSoon => 'Sắp ra mắt';

  @override
  String get errNetwork => 'Không có kết nối mạng. Vui lòng kiểm tra lại.';

  @override
  String get errTimeout => 'Yêu cầu mất quá nhiều thời gian. Vui lòng thử lại.';

  @override
  String get errUnauthorized =>
      'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';

  @override
  String get errForbidden =>
      'Tài khoản của bạn chưa được kích hoạt hoặc đã bị tạm khóa.';

  @override
  String get errNotFound => 'Không tìm thấy nội dung bạn cần.';

  @override
  String get errConflict => 'Nội dung này đã tồn tại. Vui lòng kiểm tra lại.';

  @override
  String get errValidation => 'Thông tin chưa hợp lệ. Vui lòng kiểm tra lại.';

  @override
  String get errRateLimited => 'Bạn thao tác quá nhanh. Vui lòng chờ một lát.';

  @override
  String get errServer => 'Hệ thống đang gặp sự cố. Vui lòng thử lại sau.';

  @override
  String get errUnknown => 'Đã có lỗi xảy ra. Vui lòng thử lại.';

  @override
  String errIncident(String id) {
    return 'Mã tham chiếu: $id';
  }

  @override
  String get errBadCredentials => 'Email hoặc mật khẩu không chính xác.';

  @override
  String get errWebOnlyRole =>
      'Tài khoản này được quản lý trên website TripSense. Vui lòng đăng nhập tại đó.';

  @override
  String get authWelcomeTitle => 'Chào mừng đến TripSense';

  @override
  String get authWelcomeSubtitle =>
      'Lên lịch trình từng ngày và giữ mọi thứ ở một chỗ.';

  @override
  String get authLoginTitle => 'Đăng nhập';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Mật khẩu';

  @override
  String get authLoginButton => 'Đăng nhập';

  @override
  String get authContinue => 'Tiếp tục';

  @override
  String get authPasswordStepTitle => 'Nhập mật khẩu';

  @override
  String get authChangeEmail => 'Đổi';

  @override
  String get tripLinkAdd => 'Gắn vào chuyến đi';

  @override
  String get tripLinkLinked => 'Đã gắn chuyến đi';

  @override
  String get tripLinkRemove => 'Gỡ khỏi chuyến đi';

  @override
  String get tripLinkRemoveTitle => 'Gỡ đặt chỗ này khỏi chuyến đi?';

  @override
  String get tripLinkNoTrips =>
      'Bạn chưa có chuyến đi nào. Hãy tạo chuyến trước.';

  @override
  String get reviewHelpful => 'Hữu ích';

  @override
  String get reviewCompanionTitle => 'Bạn đi cùng ai?';

  @override
  String get reviewHighlightsTitle => 'Điểm nổi bật (tối đa 5)';

  @override
  String get reviewTagSolo => 'Một mình';

  @override
  String get reviewTagCouple => 'Cặp đôi';

  @override
  String get reviewTagFamily => 'Gia đình';

  @override
  String get reviewTagFriends => 'Bạn bè';

  @override
  String get reviewTagBusiness => 'Công tác';

  @override
  String get reviewTagClean => 'Sạch sẽ';

  @override
  String get reviewTagLocation => 'Vị trí đẹp';

  @override
  String get reviewTagValue => 'Đáng tiền';

  @override
  String get reviewTagStaff => 'Nhân viên thân thiện';

  @override
  String get reviewTagScenic => 'Cảnh đẹp';

  @override
  String get reviewTagFood => 'Đồ ăn ngon';

  @override
  String get reviewTagQuiet => 'Yên tĩnh';

  @override
  String get reviewTagKids => 'Hợp gia đình';

  @override
  String get expTitle => 'Chi phí chuyến đi';

  @override
  String get expShort => 'Chi phí';

  @override
  String get expAdd => 'Thêm khoản chi';

  @override
  String get expEdit => 'Sửa khoản chi';

  @override
  String get expOk => 'Đồng ý';

  @override
  String get expRetry => 'Thử lại';

  @override
  String get expSave => 'Lưu';

  @override
  String get expDelete => 'Xóa';

  @override
  String get expTabExpenses => 'Khoản chi';

  @override
  String get expTabBalances => 'Cân bằng';

  @override
  String get expEmpty => 'Chưa có khoản chi nào. Hãy thêm khoản đầu tiên.';

  @override
  String get expHoldToDelete => 'Chạm để sửa, giữ để xóa';

  @override
  String get expEditOnWeb =>
      'Khoản này chia theo món hoặc tỉ lệ riêng, bạn hãy sửa trên web.';

  @override
  String get expWhoPaysWhom => 'Ai trả cho ai';

  @override
  String get expAllSettled => 'Mọi người đã cân bằng.';

  @override
  String get expMarkPaid => 'Đã trả';

  @override
  String get expRecordTitle => 'Ghi nhận lần trả này?';

  @override
  String get expPayments => 'Các lần trả tiền';

  @override
  String get expPending => 'Chờ xác nhận';

  @override
  String get expConfirmed => 'Đã xác nhận';

  @override
  String get expRejected => 'Đã từ chối';

  @override
  String get expCancelled => 'Đã hủy';

  @override
  String get expConfirm => 'Xác nhận đã nhận';

  @override
  String get expReject => 'Từ chối';

  @override
  String get expPeople => 'Người cùng chia';

  @override
  String get expCompanion => 'Không dùng TripSense';

  @override
  String get expAddCompanion => 'Thêm người đi cùng';

  @override
  String get expCompanionHint => 'Tên người đi cùng';

  @override
  String get expFinalize => 'Chốt sổ';

  @override
  String get expFinalizeBody =>
      'Các khoản chi sẽ bị khóa cho tới khi bạn mở lại.';

  @override
  String get expReopen => 'Mở lại sổ chi';

  @override
  String get expReopenHint => 'Lý do mở lại';

  @override
  String get expFinalizedNote => 'Sổ chi đã được chốt.';

  @override
  String get expTotal => 'Tổng chi của nhóm';

  @override
  String get expYouAreEven => 'Bạn không nợ ai';

  @override
  String get expFieldTitle => 'Chi cho việc gì?';

  @override
  String get expFieldAmount => 'Số tiền';

  @override
  String get expFieldCategory => 'Loại';

  @override
  String get expFieldPayer => 'Người trả';

  @override
  String get expFieldSplit => 'Chia cho';

  @override
  String get expSplitEven => 'Chia đều';

  @override
  String get expSplitExact => 'Nhập từng người';

  @override
  String get expNeedTitle => 'Hãy nhập tên khoản chi.';

  @override
  String get expNeedAmount => 'Hãy nhập số tiền lớn hơn 0.';

  @override
  String get expNeedPeople => 'Hãy chọn ít nhất một người.';

  @override
  String get expExactMismatch =>
      'Tổng từng người phải bằng số tiền của khoản chi.';

  @override
  String get expCatFood => 'Ăn uống';

  @override
  String get expCatLodging => 'Lưu trú';

  @override
  String get expCatTransport => 'Di chuyển';

  @override
  String get expCatTicket => 'Vé';

  @override
  String get expCatShopping => 'Mua sắm';

  @override
  String get expCatOther => 'Khác';

  @override
  String expPaidBy(String name) {
    return '$name trả';
  }

  @override
  String expDeleteTitle(String name) {
    return 'Xóa $name?';
  }

  @override
  String expYouGetBack(String amount) {
    return 'Bạn được nhận lại $amount';
  }

  @override
  String expYouOwe(String amount) {
    return 'Bạn cần trả $amount';
  }

  @override
  String expOverBudget(String amount) {
    return 'Vượt ngân sách $amount';
  }

  @override
  String expBudgetLeft(String amount) {
    return 'Ngân sách còn $amount';
  }

  @override
  String get authOr => 'hoặc';

  @override
  String get authContinueWithGoogle => 'Tiếp tục với Google';

  @override
  String get authContinueWithApple => 'Tiếp tục với Apple';

  @override
  String get authNoAccount => 'Chưa có tài khoản?';

  @override
  String get authRegisterTitle => 'Tạo tài khoản';

  @override
  String get authRegisterButton => 'Tạo tài khoản';

  @override
  String get authRegisterPasswordTitle => 'Tạo mật khẩu';

  @override
  String get authHaveAccount => 'Đã có tài khoản?';

  @override
  String get authForgotPassword => 'Quên mật khẩu?';

  @override
  String get authForgotSubtitle =>
      'Nhập email, chúng tôi sẽ gửi mã 6 chữ số cho bạn.';

  @override
  String get authSendCode => 'Gửi mã';

  @override
  String get authResetTitle => 'Đặt lại mật khẩu';

  @override
  String get authNewPassword => 'Mật khẩu mới';

  @override
  String get authResetButton => 'Cập nhật mật khẩu';

  @override
  String get errResetCode => 'Mã không đúng hoặc đã hết hạn.';

  @override
  String get authForgotUnavailable =>
      'Email chưa được đăng ký hoặc tài khoản này đăng nhập bằng Google.';

  @override
  String get exploreHeroTitle => 'Hôm nay bạn muốn đi đâu?';

  @override
  String get exploreHeroSubtitle =>
      'Tìm địa điểm, món ngon và chỗ ở cho chuyến đi tới.';

  @override
  String get exploreSuggestedTitle => 'Gợi ý cho bạn';

  @override
  String get exploreAskAi => 'Hỏi AI';

  @override
  String get reviewReadMore => 'Xem thêm';

  @override
  String get authReenterCode => 'Nhập lại mã';

  @override
  String get authResetDone => 'Đã cập nhật mật khẩu. Vui lòng đăng nhập.';

  @override
  String get authVerifyTitle => 'Xác minh email';

  @override
  String authVerifySubtitle(String email) {
    return 'Nhập mã 6 chữ số đã gửi tới $email.';
  }

  @override
  String get authOtpCode => 'Mã 6 chữ số';

  @override
  String get authVerifyButton => 'Xác minh';

  @override
  String get authResendCode => 'Gửi lại mã';

  @override
  String get authCodeSent => 'Đã gửi mã mới.';

  @override
  String get authVerified => 'Đã xác minh email. Vui lòng đăng nhập.';

  @override
  String get validationEmail => 'Email không hợp lệ';

  @override
  String validationPasswordMin(int min) {
    return 'Mật khẩu tối thiểu $min ký tự';
  }

  @override
  String get validationOtp => 'Nhập đủ mã 6 chữ số';

  @override
  String get onbEyebrow => 'Cá nhân hóa TripSense';

  @override
  String onbProgress(int current, int total) {
    return 'Bước $current / $total';
  }

  @override
  String get onbSkip => 'Bỏ qua lúc này';

  @override
  String get onbFinish => 'Hoàn tất';

  @override
  String get onbSaving => 'Đang lưu…';

  @override
  String get onbLoadRetry => 'Không tải được thiết lập của bạn. Hãy thử lại.';

  @override
  String get onbNameTitle => 'Chúng tôi nên gọi bạn là gì?';

  @override
  String get onbNameHint => 'Tên hiển thị của bạn';

  @override
  String get onbHomeTitle => 'Bạn hiện đang sinh sống tại đâu?';

  @override
  String get onbHomeSubtitle =>
      'Thông tin này giúp gợi ý các chuyến đi và điểm xuất phát phù hợp.';

  @override
  String get onbHomeHint => 'Tìm hoặc chọn thành phố của bạn…';

  @override
  String get onbVisitedTitle => 'Bạn đã từng du lịch ở những đâu?';

  @override
  String get onbVisitedSubtitle =>
      'Chọn những nơi bạn đã từng ghé thăm để AI ưu tiên gợi ý các trải nghiệm mới.';

  @override
  String get onbBucketTitle => 'Điểm đến trong mơ tiếp theo của bạn?';

  @override
  String get onbBucketSubtitle =>
      'Những nơi bạn đang ấp ủ muốn đến. AI sẽ ưu tiên xây dựng lịch trình phù hợp.';

  @override
  String get onbPlacesHint => 'Tìm hoặc gõ địa điểm khác…';

  @override
  String onbPlacesAdd(String name) {
    return 'Thêm \"$name\"';
  }

  @override
  String get onbPlacesMax => 'Tối đa 20 địa điểm cho mỗi nhóm.';

  @override
  String onbPlacesSelected(int count) {
    return 'Đã chọn $count địa điểm';
  }

  @override
  String get onbPartyTitle => 'Bạn thường đi du lịch cùng ai?';

  @override
  String get onbPartySubtitle =>
      'Thông tin này giúp gợi ý phù hợp với nhịp đi của bạn.';

  @override
  String get onbBudgetTitle =>
      'Bạn dự định chi bao nhiêu cho một người mỗi ngày?';

  @override
  String get onbBudgetSubtitle =>
      'Nhập ngân sách cho một người trong một ngày (VNĐ), rồi chọn mức chi tiêu phù hợp.';

  @override
  String get onbBudgetLabel => 'Ngân sách (VNĐ/người/ngày)';

  @override
  String get onbBudgetHint => 'Ví dụ: 700.000';

  @override
  String get onbBudgetInvalid =>
      'Vui lòng nhập số tiền nguyên từ 1 đến 1.000.000.000 VNĐ.';

  @override
  String get onbStayTitle => 'Bạn thích ở đâu khi du lịch?';

  @override
  String get onbStaySubtitle =>
      'Chọn một hoặc nhiều kiểu lưu trú phù hợp với bạn.';

  @override
  String get onbFoodTitle => 'Bạn thích ăn uống thế nào khi du lịch?';

  @override
  String get onbFoodSubtitle =>
      'Chọn những trải nghiệm ẩm thực bạn muốn khám phá.';

  @override
  String get onbActivityTitle => 'Bạn thích làm gì khi du lịch?';

  @override
  String get onbActivitySubtitle =>
      'Chọn những trải nghiệm làm cuối tuần của bạn đáng nhớ.';

  @override
  String get onbCustomAddOther => 'Thêm lựa chọn khác';

  @override
  String get onbCustomHint => 'Nhập lựa chọn của bạn…';

  @override
  String get onbCustomAdd => 'Thêm';

  @override
  String get onbCustomRemove => 'Xóa lựa chọn';

  @override
  String get onbNoteTitle =>
      'Còn điều gì đặc biệt về bạn mà TripSense nên biết?';

  @override
  String get onbNoteSubtitle =>
      'Chia sẻ về phong cách riêng, lưu ý ăn uống hoặc mong muốn để AI cá nhân hóa chuyến đi.';

  @override
  String get onbNoteHint =>
      'Ví dụ: Tôi thích du lịch chậm, chụp ảnh film, tìm quán cafe yên tĩnh…';

  @override
  String onbNoteCount(int current, int max) {
    return '$current / $max ký tự';
  }

  @override
  String get onbTagPhoto => 'Thích chụp ảnh & ngắm cảnh';

  @override
  String get onbTagCafe => 'Mê quán cafe đẹp & yên tĩnh';

  @override
  String get onbTagNature => 'Hòa mình vào thiên nhiên';

  @override
  String get onbTagBeach => 'Đi biển ngắm cảnh';

  @override
  String get onbTagTrek => 'Trekking mạo hiểm';

  @override
  String get onbTagVegetarian => 'Ưa chuộng món ăn chay';

  @override
  String get onbValidationFailed =>
      'Dữ liệu thiết lập chưa đầy đủ hoặc không hợp lệ. Vui lòng kiểm tra lại ngân sách và các bước trước đó.';

  @override
  String get optSolo => 'Đi một mình';

  @override
  String get optCouple => 'Đi đôi';

  @override
  String get optFriends => 'Cùng bạn bè';

  @override
  String get optFamily => 'Cùng gia đình';

  @override
  String get optBudget => 'Tiết kiệm';

  @override
  String get optMidRange => 'Tầm trung';

  @override
  String get optPremium => 'Cao cấp';

  @override
  String get optHotel => 'Khách sạn';

  @override
  String get optHomestay => 'Homestay';

  @override
  String get optResort => 'Resort';

  @override
  String get optHostel => 'Hostel';

  @override
  String get optLocalFood => 'Ẩm thực địa phương';

  @override
  String get optStreetFood => 'Ẩm thực đường phố';

  @override
  String get optFineDining => 'Ẩm thực cao cấp';

  @override
  String get optCafe => 'Quán cà phê chill';

  @override
  String get optNature => 'Thiên nhiên & Sinh thái';

  @override
  String get optHiking => 'Trekking & Leo núi';

  @override
  String get optCulture => 'Văn hóa & Lịch sử';

  @override
  String get optBeach => 'Đi biển ngắm cảnh';

  @override
  String get optNightlife => 'Cuộc sống về đêm';

  @override
  String get navChat => 'Trò chuyện';

  @override
  String get navSaved => 'Đã lưu';

  @override
  String onbProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get exploreSearchHint => 'Tìm địa điểm, món ăn, quán cà phê…';

  @override
  String get exploreClearSearch => 'Xóa tìm kiếm';

  @override
  String get exploreTabForYou => 'Dành cho bạn';

  @override
  String get exploreTabFood => 'Ẩm thực';

  @override
  String get exploreTabCafes => 'Cà phê';

  @override
  String explorePlacesIn(String city) {
    return 'Địa điểm ở $city';
  }

  @override
  String explorePlanTitle(String city) {
    return 'Lên lịch trình đi $city';
  }

  @override
  String get explorePlanBody =>
      'Cho biết số ngày và ngân sách, TripSense xếp lịch từng ngày.';

  @override
  String get exploreTabStays => 'Lưu trú';

  @override
  String get exploreTabAttractions => 'Tham quan';

  @override
  String get exploreEmptyTitle => 'Không tìm thấy địa điểm';

  @override
  String get exploreEmptyHint => 'Hãy thử từ khóa hoặc điểm đến khác.';

  @override
  String exploreSearchResults(String query) {
    return 'Kết quả cho \"$query\"';
  }

  @override
  String get exploreFallbackNote =>
      'Đang hiển thị địa điểm nổi bật trong khi chúng tôi cá nhân hóa gợi ý cho bạn.';

  @override
  String get exploreChooseDestination => 'Chọn điểm đến';

  @override
  String placeReviewsCount(int count) {
    return '($count)';
  }

  @override
  String placeOpenToday(String hours) {
    return 'Hôm nay: $hours';
  }

  @override
  String get placeAbout => 'Giới thiệu';

  @override
  String get placeHours => 'Giờ mở cửa';

  @override
  String get placeContact => 'Liên hệ';

  @override
  String get placeReviews => 'Đánh giá từ nguồn khác';

  @override
  String get placeAddress => 'Địa chỉ';

  @override
  String get placeNoPhoto => 'Chưa có ảnh';

  @override
  String get placeBack => 'Quay lại';

  @override
  String get commonSave => 'Lưu';

  @override
  String get commonCreate => 'Tạo';

  @override
  String get commonDelete => 'Xóa';

  @override
  String get commonEdit => 'Sửa';

  @override
  String get savedTitle => 'Địa điểm đã lưu';

  @override
  String get savedDescription => 'Tất cả địa điểm bạn đã lưu để xem sau.';

  @override
  String get savedEmptyTitle => 'Chưa có địa điểm đã lưu';

  @override
  String get savedEmptyHint =>
      'Lưu địa điểm từ trang Khám phá để xem lại tại đây.';

  @override
  String get savedAll => 'Tất cả';

  @override
  String get savedManageCollections => 'Quản lý bộ sưu tập';

  @override
  String get savedLoadMoreFailed => 'Không tải thêm được địa điểm.';

  @override
  String get saveButtonSave => 'Lưu địa điểm';

  @override
  String get saveButtonSaved => 'Đã lưu. Sửa bộ sưu tập';

  @override
  String get saveToCollection => 'Lưu vào bộ sưu tập';

  @override
  String get collectionsTitle => 'Bộ sưu tập';

  @override
  String get collectionsDescription =>
      'Sắp xếp các địa điểm đã lưu theo bộ sưu tập.';

  @override
  String get collectionCreate => 'Tạo bộ sưu tập';

  @override
  String get collectionRename => 'Đổi tên bộ sưu tập';

  @override
  String get collectionDelete => 'Xóa bộ sưu tập';

  @override
  String get collectionDeleteHint =>
      'Bộ sưu tập sẽ bị xóa. Địa điểm vẫn còn trong các bộ sưu tập khác.';

  @override
  String get collectionNameHint => 'Tên bộ sưu tập mới';

  @override
  String get savedExploreAction => 'Khám phá địa điểm';

  @override
  String get savedCollectionEmptyTitle => 'Bộ sưu tập này chưa có địa điểm';

  @override
  String get savedCollectionEmptyHint =>
      'Nhấn tim trên một địa điểm rồi chọn bộ sưu tập này.';

  @override
  String get collectionNameExample => 'Ví dụ: Quán cà phê Đà Lạt';

  @override
  String get collectionsEmptyTitle => 'Chưa có bộ sưu tập';

  @override
  String get collectionsEmptyHint =>
      'Tạo bộ sưu tập để sắp xếp những địa điểm bạn muốn ghi nhớ.';

  @override
  String collectionPlacesCount(int count) {
    return '$count địa điểm';
  }

  @override
  String get exploreShowMap => 'Bản đồ';

  @override
  String get exploreShowList => 'Danh sách';

  @override
  String get placeLocation => 'Vị trí';

  @override
  String get tripsTitle => 'Chuyến đi của bạn';

  @override
  String get tripsDescription =>
      'Lên kế hoạch, chia sẻ và theo dõi mọi hành trình.';

  @override
  String get tripsEmptyTitle => 'Chưa có chuyến đi nào';

  @override
  String get tripsEmptyHint =>
      'Tạo chuyến đi đầu tiên để bắt đầu lên kế hoạch.';

  @override
  String get tripsLoadMoreFailed => 'Không tải thêm được chuyến đi.';

  @override
  String get tripCreate => 'Lên kế hoạch';

  @override
  String get tripCreateTitle => 'Chuyến đi mới';

  @override
  String get tripCreateSubmit => 'Tạo chuyến đi';

  @override
  String get tripFieldName => 'Tên chuyến đi';

  @override
  String get tripFieldDestination => 'Điểm đến';

  @override
  String get tripFieldStart => 'Ngày bắt đầu';

  @override
  String get tripFieldEnd => 'Ngày kết thúc';

  @override
  String get tripFieldTravelers => 'Số người đi';

  @override
  String get tripFieldBudget => 'Ngân sách (VND)';

  @override
  String get tripFieldNotes => 'Ghi chú';

  @override
  String get tripPickDate => 'Chọn ngày';

  @override
  String get tripDatesInvalid => 'Ngày kết thúc phải từ ngày bắt đầu trở đi.';

  @override
  String get tripNumberInvalid => 'Nhập một số hợp lệ.';

  @override
  String tripDaysCount(int count) {
    return '$count ngày';
  }

  @override
  String get tripStatusDraft => 'Bản nháp';

  @override
  String get tripStatusUpcoming => 'Sắp tới';

  @override
  String get tripStatusOngoing => 'Đang diễn ra';

  @override
  String get tripStatusCompleted => 'Đã hoàn thành';

  @override
  String get tripStatusCancelled => 'Đã hủy';

  @override
  String get tripStatusArchived => 'Đã lưu trữ';

  @override
  String get tripItinerary => 'Lịch trình';

  @override
  String tripDayLabel(int number) {
    return 'Ngày $number';
  }

  @override
  String get tripDayEmpty => 'Chưa có kế hoạch cho ngày này.';

  @override
  String get tripAddStop => 'Thêm điểm';

  @override
  String get tripAddItem => 'Thêm vào ngày này';

  @override
  String get tripItemTitle => 'Bạn sẽ làm gì?';

  @override
  String get tripItemStart => 'Giờ bắt đầu';

  @override
  String get tripItemEnd => 'Giờ kết thúc';

  @override
  String get tripItemNotes => 'Ghi chú';

  @override
  String get tripItemTypePlace => 'Địa điểm';

  @override
  String get tripItemTypeMeal => 'Bữa ăn';

  @override
  String get tripItemTypeHotel => 'Khách sạn';

  @override
  String get tripItemTypeFlight => 'Chuyến bay';

  @override
  String get tripItemTypeTransfer => 'Di chuyển';

  @override
  String get tripItemTypeActivity => 'Hoạt động';

  @override
  String get tripItemTypeNote => 'Ghi chú';

  @override
  String get tripItemMarkDone => 'Đánh dấu đã xong';

  @override
  String get tripItemMarkPlanned => 'Đánh dấu đã lên kế hoạch';

  @override
  String get tripItemSkip => 'Bỏ qua';

  @override
  String get tripItemDelete => 'Xóa khỏi lịch trình';

  @override
  String get tripItemDeleteHint => 'Mục này sẽ bị xóa khỏi ngày.';

  @override
  String get tripReadOnly =>
      'Bạn chỉ có thể xem chuyến đi này, không thể chỉnh sửa.';

  @override
  String get tripCancelTrip => 'Hủy chuyến đi';

  @override
  String get tripConfirmTrip => 'Xác nhận chuyến đi';

  @override
  String get tripDelete => 'Xóa chuyến đi';

  @override
  String get tripDeleteHint =>
      'Chuyến đi và lịch trình sẽ bị xóa với tất cả mọi người.';

  @override
  String get tripMembers => 'Thành viên & lời mời';

  @override
  String get tripInvite => 'Mời';

  @override
  String get tripInviteEmail => 'Địa chỉ email';

  @override
  String get tripInviteSent => 'Đã gửi lời mời.';

  @override
  String get tripRoleOwner => 'Chủ chuyến đi';

  @override
  String get tripRoleEditor => 'Người chỉnh sửa';

  @override
  String get tripRoleViewer => 'Người xem';

  @override
  String get tripMemberRemove => 'Xóa khỏi chuyến đi';

  @override
  String get tripLeave => 'Rời chuyến đi';

  @override
  String get tripLeaveHint => 'Bạn sẽ không còn truy cập được chuyến đi này.';

  @override
  String get tripPendingInvites => 'Lời mời đang chờ';

  @override
  String tripInvitationsBanner(int count) {
    return '$count lời mời tham gia chuyến đi';
  }

  @override
  String tripInvitationFrom(String trip, String role) {
    return '$trip, vai trò $role';
  }

  @override
  String get tripInvitationAccept => 'Chấp nhận';

  @override
  String get tripInvitationDecline => 'Từ chối';

  @override
  String get tripJoinTitle => 'Tham gia chuyến đi';

  @override
  String get tripJoinInvalid => 'Liên kết mời không hợp lệ hoặc đã hết hạn.';

  @override
  String get navSettings => 'Cài đặt';

  @override
  String get profileEdit => 'Chỉnh sửa hồ sơ';

  @override
  String get profileName => 'Tên hiển thị';

  @override
  String get profileBio => 'Giới thiệu';

  @override
  String get profileLocation => 'Nơi ở';

  @override
  String get profileSaved => 'Đã lưu hồ sơ';

  @override
  String get profileEmptyBio =>
      'Thêm vài dòng giới thiệu để mọi người biết bạn hơn.';

  @override
  String get settingsLanguage => 'Ngôn ngữ';

  @override
  String get settingsLanguageVi => 'Tiếng Việt';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsAccount => 'Tài khoản';

  @override
  String get settingsChangePassword => 'Đổi mật khẩu';

  @override
  String get settingsCurrentPassword => 'Mật khẩu hiện tại';

  @override
  String get settingsNewPassword => 'Mật khẩu mới';

  @override
  String get settingsPasswordChanged => 'Đã cập nhật mật khẩu';

  @override
  String get settingsPasswordWrong => 'Mật khẩu hiện tại không đúng';

  @override
  String get settingsNoPassword =>
      'Tài khoản này chưa có mật khẩu. Hãy dùng “Quên mật khẩu” ở màn đăng nhập để đặt mật khẩu.';

  @override
  String get tripReorderHint => 'Nhấn giữ và kéo để sắp xếp lại';

  @override
  String get tripReorderConflict =>
      'Ngày này vừa được thay đổi ở nơi khác. Đã tải lại thứ tự mới nhất.';

  @override
  String get placeAddToTrip => 'Thêm vào chuyến đi';

  @override
  String get placeChooseTrip => 'Chọn chuyến đi';

  @override
  String get placeNewTrip => 'Tạo chuyến đi mới';

  @override
  String get placeNoTrips => 'Bạn chưa có chuyến đi nào.';

  @override
  String get placeInTrip => 'Đã có trong chuyến đi này';

  @override
  String placeAddedToTrip(String trip) {
    return 'Đã thêm vào $trip';
  }

  @override
  String placeRemovedFromTrip(String trip) {
    return 'Đã xóa khỏi $trip';
  }

  @override
  String get placeGallery => 'Ảnh';

  @override
  String get placeClose => 'Đóng';

  @override
  String get placeDirections => 'Chỉ đường';

  @override
  String get placeDirectionsFailed => 'Không mở được ứng dụng bản đồ.';

  @override
  String placeDistanceAway(String distance) {
    return 'Cách bạn $distance';
  }

  @override
  String get placeLocationOff => 'Bật vị trí để xem khoảng cách.';

  @override
  String get exploreLoadMore => 'Tải thêm';

  @override
  String get savedSearchHint => 'Tìm trong địa điểm đã lưu';

  @override
  String get savedSearchEmpty =>
      'Không có địa điểm đã lưu nào khớp với tìm kiếm.';

  @override
  String get profileChangeAvatar => 'Đổi ảnh đại diện';

  @override
  String get profileChangeCover => 'Đổi ảnh bìa';

  @override
  String get profileUploadFailed => 'Không tải được ảnh lên. Vui lòng thử lại.';

  @override
  String get profileSocialLinks => 'Liên kết mạng xã hội';

  @override
  String get profileFacebook => 'Liên kết Facebook';

  @override
  String get profileInstagram => 'Liên kết Instagram';

  @override
  String get profileSocialInvalid => 'Nhập liên kết https hợp lệ.';

  @override
  String get settingsLogoutAll => 'Đăng xuất khỏi mọi thiết bị';

  @override
  String get settingsLogoutAllHint =>
      'Bạn sẽ bị đăng xuất ở mọi nơi, kể cả thiết bị này.';

  @override
  String get settingsSupport => 'Hỗ trợ';

  @override
  String get supportTitle => 'Hỗ trợ';

  @override
  String get supportFaqTitle => 'Câu hỏi thường gặp';

  @override
  String get supportFaq1Q => 'Làm sao để lên kế hoạch chuyến đi?';

  @override
  String get supportFaq1A =>
      'Mở tab Chuyến đi, nhấn \"Tạo chuyến đi\", chọn điểm đến và ngày đi, rồi thêm địa điểm vào từng ngày.';

  @override
  String get supportFaq2Q => 'Làm sao để mời bạn bè?';

  @override
  String get supportFaq2A =>
      'Mở một chuyến đi, nhấn Thành viên và gửi lời mời qua email. Bạn chọn quyền chỉnh sửa hoặc chỉ xem.';

  @override
  String get supportFaq3Q => 'Vì sao tôi không thấy khoảng cách?';

  @override
  String get supportFaq3A =>
      'Khoảng cách cần quyền vị trí. Hãy bật trong cài đặt điện thoại rồi mở lại địa điểm.';

  @override
  String get supportContactTitle => 'Liên hệ';

  @override
  String get supportContactBody =>
      'Gửi email tới support@tripsense.vn, chúng tôi sẽ phản hồi trong vòng một ngày làm việc.';

  @override
  String get calendarUpcoming => 'Chuyến đi sắp tới';

  @override
  String get calendarTitle => 'Lịch';

  @override
  String get calendarToday => 'Hôm nay';

  @override
  String get calendarPrevMonth => 'Tháng trước';

  @override
  String get calendarNextMonth => 'Tháng sau';

  @override
  String get calendarTripsOnDay => 'Chuyến đi trong ngày';

  @override
  String get calendarPlansOnDay => 'Kế hoạch';

  @override
  String get calendarNothingToday => 'Chưa có kế hoạch cho ngày này.';

  @override
  String get calendarOpenCalendar => 'Xem lịch';

  @override
  String get calendarAllDay => 'Cả ngày';

  @override
  String get chatTitle => 'Tin nhắn';

  @override
  String get chatDescription =>
      'Trò chuyện với các du khách khác về chuyến đi và kế hoạch.';

  @override
  String get chatNew => 'Tin nhắn mới';

  @override
  String get chatEmptyTitle => 'Chưa có cuộc trò chuyện nào';

  @override
  String get chatEmptyHint => 'Bắt đầu bằng nút phía trên.';

  @override
  String get chatRequests => 'Tin nhắn chờ';

  @override
  String chatRequestFrom(String name) {
    return '$name muốn nhắn tin cho bạn';
  }

  @override
  String get chatAccept => 'Chấp nhận';

  @override
  String get chatDecline => 'Từ chối';

  @override
  String chatWaitingFor(String name) {
    return 'Đang chờ $name chấp nhận tin nhắn của bạn.';
  }

  @override
  String get chatDeclinedNotice => 'Cuộc trò chuyện này đã bị từ chối.';

  @override
  String get chatComposerHint => 'Nhập tin nhắn';

  @override
  String get chatSend => 'Gửi';

  @override
  String get chatSending => 'Đang gửi';

  @override
  String get chatFailed => 'Chưa gửi được. Chạm để thử lại.';

  @override
  String get chatRead => 'Đã xem';

  @override
  String get chatDelivered => 'Đã nhận';

  @override
  String get chatOnline => 'Đang hoạt động';

  @override
  String get chatMute => 'Tắt thông báo';

  @override
  String get chatUnmute => 'Bật thông báo';

  @override
  String get chatBlock => 'Chặn';

  @override
  String get chatBlockTitle => 'Chặn người này?';

  @override
  String chatBlockBody(String name) {
    return '$name sẽ không thể nhắn tin cho bạn nữa.';
  }

  @override
  String get chatReport => 'Báo cáo';

  @override
  String get chatReportTitle => 'Báo cáo cuộc trò chuyện';

  @override
  String get chatReportHint => 'Điều gì đã xảy ra?';

  @override
  String get chatReportSent => 'Đã gửi báo cáo. Cảm ơn bạn.';

  @override
  String get chatYouPrefix => 'Bạn:';

  @override
  String get chatBlockedUsers => 'Người đã chặn';

  @override
  String get chatNoBlocked => 'Bạn chưa chặn ai.';

  @override
  String get chatUnblock => 'Bỏ chặn';

  @override
  String get chatSearchHint => 'Tìm người theo tên';

  @override
  String get chatSearchMin => 'Nhập ít nhất 2 ký tự.';

  @override
  String get chatNoResults => 'Không tìm thấy ai.';

  @override
  String get chatSharedTrip => 'Đã chia sẻ một chuyến đi';

  @override
  String get chatTripUnavailable => 'Chuyến đi này không còn khả dụng.';

  @override
  String get chatOffer => 'Phiếu đặt chỗ';

  @override
  String get chatYesterday => 'Hôm qua';

  @override
  String get chatMessageDeleted => 'Tin nhắn';

  @override
  String get chatPermissionHint =>
      'Tin nhắn chỉ hiển thị giữa bạn và người kia.';

  @override
  String get chatMenu => 'Tùy chọn cuộc trò chuyện';

  @override
  String get chatOpenFailed => 'Không mở được cuộc trò chuyện. Hãy thử lại.';

  @override
  String get chatActionFailed => 'Có lỗi xảy ra. Hãy thử lại.';

  @override
  String get notifTitle => 'Thông báo';

  @override
  String get notifBell => 'Thông báo';

  @override
  String get notifAll => 'Tất cả';

  @override
  String get notifFilterTrips => 'Chuyến đi';

  @override
  String get notifFilterHotels => 'Khách sạn';

  @override
  String get notifFilterChat => 'Tin nhắn';

  @override
  String get notifEmpty => 'Bạn đã xem hết thông báo.';

  @override
  String get notifMarkAllRead => 'Đánh dấu đã đọc tất cả';

  @override
  String get notifTripInvitationTitle => 'Lời mời tham gia chuyến đi';

  @override
  String notifTripInvitationBody(String inviter, String trip) {
    return '$inviter mời bạn cộng tác chuyến đi \"$trip\".';
  }

  @override
  String get notifSomeone => 'Một thành viên';

  @override
  String get notifNewTrip => 'một chuyến đi mới';

  @override
  String get notifInvitationAccepted => 'Bạn đã tham gia chuyến đi.';

  @override
  String get notifInvitationDeclined => 'Đã từ chối lời mời.';

  @override
  String get notifChatTitle => 'Tin nhắn chưa đọc';

  @override
  String notifChatBody(int conversations, int messages) {
    return '$conversations cuộc trò chuyện có $messages tin nhắn chưa đọc.';
  }

  @override
  String get notifHotelDefault => 'Cập nhật đặt phòng khách sạn';

  @override
  String get notifHotelConfirmed => 'Đặt phòng đã được xác nhận';

  @override
  String get notifHotelCancelled => 'Đặt phòng đã được hủy';

  @override
  String get notifHotelExpired => 'Thời gian giữ phòng đã hết hạn';

  @override
  String get notifHotelCheckedIn => 'Đã nhận phòng';

  @override
  String get notifHotelCheckedOut => 'Đã trả phòng';

  @override
  String get notifHotelDetails => 'Xem chi tiết trong mục đặt phòng của bạn.';

  @override
  String get notifOpenFailed => 'Không cập nhật được thông báo. Hãy thử lại.';

  @override
  String get plannerWelcomeTitle => 'Bạn muốn đi đâu?';

  @override
  String get plannerWelcomeHint =>
      'Cho mình biết điểm đến, thời gian và ngân sách. Mình sẽ soạn lịch trình từng ngày để bạn lưu thành chuyến đi.';

  @override
  String get plannerSuggestion1 => '3 ngày ở Đà Nẵng cho 2 người, tầm trung';

  @override
  String get plannerSuggestion2 => 'Cuối tuần ăn uống ở Hà Nội';

  @override
  String get plannerSuggestion3 => 'Một tuần cùng gia đình ở Phú Quốc';

  @override
  String get plannerInputHint => 'Mô tả chuyến đi của bạn';

  @override
  String get plannerSend => 'Gửi';

  @override
  String get plannerStop => 'Dừng';

  @override
  String get plannerHistory => 'Kế hoạch đã lưu';

  @override
  String get plannerNewChat => 'Kế hoạch mới';

  @override
  String get plannerHistoryEmpty =>
      'Chưa có kế hoạch nào. Hãy nhờ AI lên lịch trình và nó sẽ hiện ở đây.';

  @override
  String get plannerDeleteTitle => 'Xóa kế hoạch này?';

  @override
  String get plannerDeleteBody =>
      'Cuộc trò chuyện sẽ bị xóa. Các chuyến đi đã tạo vẫn được giữ.';

  @override
  String get plannerDelete => 'Xóa';

  @override
  String get plannerSaveChanges => 'Lưu thay đổi';

  @override
  String plannerReplaceBody(String days) {
    return '$days trong chuyến đi sẽ được thay bằng bản này. Bình luận, cảm xúc và chi phí đã ghi trên các điểm của những ngày đó có thể mất.';
  }

  @override
  String get plannerDraftNotSaved => 'Bản nháp chưa lưu vào chuyến đi';

  @override
  String get plannerSaved => 'Đã lưu thay đổi.';

  @override
  String get plannerPreview => 'Xem lịch trình';

  @override
  String get plannerPreviewAsk => 'Nhờ AI sửa';

  @override
  String plannerPreviewSelected(int selected, int total) {
    return 'Đã chọn $selected/$total điểm';
  }

  @override
  String get plannerThinking => 'Đang suy nghĩ';

  @override
  String get plannerToolSearch => 'Đang tìm địa điểm';

  @override
  String get plannerToolBrief => 'Đang ghi nhận thông tin chuyến đi';

  @override
  String get plannerToolProposal => 'Đang soạn lịch trình';

  @override
  String get plannerToolWeather => 'Đang xem thời tiết';

  @override
  String get plannerToolGeneric => 'Đang xử lý';

  @override
  String get plannerReplyFailed => 'Phản hồi bị gián đoạn.';

  @override
  String get plannerRetry => 'Thử lại';

  @override
  String get plannerLoadFailed => 'Không tải được cuộc trò chuyện này.';

  @override
  String plannerProposalMeta(int days, int stops) {
    return '$days ngày, $stops điểm';
  }

  @override
  String plannerDayTitle(int day, String theme) {
    return 'Ngày $day: $theme';
  }

  @override
  String get plannerProposalCreate => 'Tạo chuyến đi';

  @override
  String get plannerProposalAdd => 'Thêm vào chuyến đi';

  @override
  String get plannerProposalApplied => 'Đã lưu vào chuyến đi';

  @override
  String get plannerOpenTrip => 'Mở chuyến đi';

  @override
  String get plannerPickStart => 'Chọn ngày bắt đầu chuyến đi';

  @override
  String get plannerCreated => 'Đã tạo chuyến đi.';

  @override
  String get plannerAdded => 'Đã thêm vào chuyến đi.';

  @override
  String get plannerLinkedTrip => 'Đã liên kết với chuyến đi';

  @override
  String get collectionDefaultName => 'Yêu thích';

  @override
  String saveQuickDone(String name) {
    return 'Đã lưu vào $name';
  }

  @override
  String get saveQuickChange => 'Đổi';

  @override
  String get tripsSubtitle =>
      'Lên kế hoạch, chia sẻ và lưu giữ hành trình của bạn.';

  @override
  String get tripsNew => 'Tạo chuyến đi';

  @override
  String get tripsFilterAll => 'Tất cả';

  @override
  String get tripsFilterOngoing => 'Đang diễn ra';

  @override
  String get tripsFilterUpcoming => 'Sắp tới';

  @override
  String get tripsFilterPast => 'Đã qua';

  @override
  String get tripsEmptyBody =>
      'Tạo chuyến đi đầu tiên và bắt đầu thêm địa điểm.';

  @override
  String get tripsEmptyFilter => 'Không có chuyến đi nào trong mục này.';

  @override
  String tripsDays(int count) {
    return '$count ngày';
  }

  @override
  String tripsTravelers(int count) {
    return '$count người';
  }

  @override
  String get tripFormCreateTitle => 'Chuyến đi mới';

  @override
  String get tripFormEditTitle => 'Sửa chuyến đi';

  @override
  String get tripFormName => 'Tên chuyến đi';

  @override
  String get tripFormDestination => 'Điểm đến';

  @override
  String get tripFormDates => 'Ngày đi';

  @override
  String get tripFormPickDates => 'Chọn ngày';

  @override
  String get tripFormTravelers => 'Số người';

  @override
  String get tripFormBudget => 'Ngân sách (VND)';

  @override
  String get tripFormNotes => 'Ghi chú';

  @override
  String get tripFormSave => 'Lưu chuyến đi';

  @override
  String get tripFormNameRequired => 'Hãy nhập tên chuyến đi.';

  @override
  String get tripFormDestinationRequired => 'Hãy nhập điểm đến.';

  @override
  String get tripFormDatesRequired => 'Hãy chọn ngày đi.';

  @override
  String get tripFormTooLong => 'Chuyến đi tối đa 30 ngày.';

  @override
  String get tripDetailEdit => 'Sửa chuyến đi';

  @override
  String get tripDetailMembers => 'Thành viên';

  @override
  String get tripDetailBudget => 'Ngân sách';

  @override
  String get tripDetailShare => 'Chia sẻ lịch trình';

  @override
  String get tripDetailShareCommunity => 'Chia sẻ lên cộng đồng';

  @override
  String get tripDetailExport => 'Xuất lịch trình';

  @override
  String get tripDetailDelete => 'Xóa chuyến đi';

  @override
  String get tripDetailLeave => 'Rời chuyến đi';

  @override
  String get tripDetailDeleteTitle => 'Xóa chuyến đi này?';

  @override
  String get tripDetailDeleteBody => 'Chuyến đi và lịch trình sẽ bị xóa.';

  @override
  String get tripDetailLeaveTitle => 'Rời chuyến đi này?';

  @override
  String get tripDetailLeaveBody =>
      'Bạn sẽ không còn truy cập được lịch trình này.';

  @override
  String get tripDetailDeleted => 'Đã xóa chuyến đi.';

  @override
  String tripDetailDay(int number) {
    return 'Ngày $number';
  }

  @override
  String get tripDetailNoItems => 'Chưa có kế hoạch cho ngày này.';

  @override
  String get tripDetailAddItem => 'Thêm vào ngày này';

  @override
  String get tripDetailReadOnly => 'Bạn chỉ có thể xem chuyến đi này.';

  @override
  String tripDetailItems(int count) {
    return '$count mục';
  }

  @override
  String get tripDetailMoveUp => 'Chuyển lên';

  @override
  String get tripDetailMoveDown => 'Chuyển xuống';

  @override
  String get tripDetailOpenMap => 'Mở bản đồ';

  @override
  String get itemTypePlace => 'Địa điểm';

  @override
  String get itemTypeMeal => 'Bữa ăn';

  @override
  String get itemTypeHotel => 'Lưu trú';

  @override
  String get itemTypeFlight => 'Chuyến bay';

  @override
  String get itemTypeTransfer => 'Di chuyển';

  @override
  String get itemTypeActivity => 'Hoạt động';

  @override
  String get itemTypeNote => 'Ghi chú';

  @override
  String get itemStatusPlanned => 'Dự kiến';

  @override
  String get itemStatusDone => 'Đã xong';

  @override
  String get itemStatusSkipped => 'Bỏ qua';

  @override
  String get itemStatusCancelled => 'Đã hủy';

  @override
  String get itemFormAddTitle => 'Thêm vào lịch trình';

  @override
  String get itemFormEditTitle => 'Sửa mục';

  @override
  String get itemFormType => 'Loại';

  @override
  String get itemFormTitle => 'Tiêu đề';

  @override
  String get itemFormTitleRequired => 'Hãy nhập tiêu đề.';

  @override
  String get itemFormStart => 'Bắt đầu';

  @override
  String get itemFormEnd => 'Kết thúc';

  @override
  String get itemFormNotes => 'Ghi chú';

  @override
  String get itemFormStatus => 'Trạng thái';

  @override
  String get itemFormPickPlace => 'Tìm địa điểm (không bắt buộc)';

  @override
  String get itemFormTimeOrder => 'Giờ kết thúc phải sau giờ bắt đầu.';

  @override
  String get itemFormSave => 'Lưu';

  @override
  String get itemFormDelete => 'Xóa mục';

  @override
  String get itemFormNoTime => 'Chưa đặt';

  @override
  String get placePickerHint => 'Tìm địa điểm ở Đà Nẵng, Huế, Hội An';

  @override
  String get placePickerEmpty => 'Không tìm thấy địa điểm.';

  @override
  String get tripConflict =>
      'Có người khác vừa thay đổi chuyến đi. Đã tải lại bản mới nhất.';

  @override
  String get membersTitle => 'Thành viên';

  @override
  String get membersInvite => 'Mời qua email';

  @override
  String get membersInviteEmail => 'Địa chỉ email';

  @override
  String get membersInviteMessage => 'Lời nhắn (không bắt buộc)';

  @override
  String get membersInviteSend => 'Gửi lời mời';

  @override
  String get membersInviteSent => 'Đã gửi lời mời.';

  @override
  String get membersPending => 'Lời mời đang chờ';

  @override
  String get membersRoleOwner => 'Chủ chuyến đi';

  @override
  String get membersRoleEditor => 'Có thể sửa';

  @override
  String get membersRoleViewer => 'Chỉ xem';

  @override
  String get membersRemove => 'Xóa khỏi chuyến đi';

  @override
  String get membersRemoveTitle => 'Xóa thành viên này?';

  @override
  String get membersYou => 'Bạn';

  @override
  String get membersInvalidEmail => 'Hãy nhập email hợp lệ.';

  @override
  String get invitesBannerTitle => 'Bạn có lời mời chuyến đi';

  @override
  String invitesFrom(String name, String role) {
    return '$name mời bạn với vai trò $role';
  }

  @override
  String get invitesAccept => 'Chấp nhận';

  @override
  String get invitesDecline => 'Từ chối';

  @override
  String get invitesAccepted => 'Bạn đã tham gia chuyến đi.';

  @override
  String get invitesDeclined => 'Đã từ chối lời mời.';

  @override
  String get joinTitle => 'Tham gia chuyến đi';

  @override
  String get joinInvitedTo => 'Bạn được mời tham gia';

  @override
  String joinAsRole(String role) {
    return 'với vai trò $role';
  }

  @override
  String get joinNotPending => 'Lời mời này không còn hiệu lực.';

  @override
  String get joinMissingToken => 'Liên kết lời mời không đầy đủ.';

  @override
  String get budgetTitle => 'Ngân sách chuyến đi';

  @override
  String get budgetTotal => 'Tổng ngân sách';

  @override
  String get budgetPerDay => 'Mỗi ngày';

  @override
  String get budgetPerPerson => 'Mỗi người';

  @override
  String get budgetNotSet => 'Chưa đặt ngân sách. Hãy sửa chuyến đi để thêm.';

  @override
  String get budgetEdit => 'Đặt ngân sách';

  @override
  String get calendarNoTrips => 'Không có chuyến đi trong ngày này.';

  @override
  String exportHeader(String destination, String name) {
    return '$name, $destination';
  }

  @override
  String exportDay(String date, int number) {
    return 'Ngày $number ($date)';
  }

  @override
  String get exportEmpty => 'Chưa có kế hoạch';

  @override
  String get reviewNone => 'Chưa có đánh giá từ du khách';

  @override
  String reviewCount(int count) {
    return '$count đánh giá';
  }

  @override
  String get reviewWrite => 'Viết đánh giá';

  @override
  String get reviewEdit => 'Sửa đánh giá';

  @override
  String get reviewDelete => 'Xóa đánh giá';

  @override
  String get reviewDeleteTitle => 'Xóa đánh giá của bạn?';

  @override
  String get reviewHint => 'Chia sẻ trải nghiệm của bạn (ít nhất 10 ký tự)';

  @override
  String get reviewTooShort => 'Hãy viết ít nhất 10 ký tự.';

  @override
  String get reviewSubmit => 'Gửi đánh giá';

  @override
  String get reviewUnavailable => 'Hiện chưa tải được đánh giá của du khách.';

  @override
  String get placeCommunityReviews => 'Đánh giá từ du khách';

  @override
  String get placeNearby => 'Địa điểm gần đây';

  @override
  String get placeShare => 'Chia sẻ';

  @override
  String get placeCall => 'Gọi điện';

  @override
  String get placeWebsite => 'Trang web';

  @override
  String placePhotoCount(String current, String total) {
    return '$current / $total';
  }

  @override
  String get addToTripTitle => 'Thêm vào chuyến đi';

  @override
  String get addToTripPickDay => 'Chọn ngày';

  @override
  String get addToTripNoTrips =>
      'Hãy tạo chuyến đi trước rồi thêm địa điểm vào.';

  @override
  String get addToTripDone => 'Đã thêm vào lịch trình.';

  @override
  String addToTripConfirm(String day) {
    return 'Thêm vào $day';
  }

  @override
  String get locationDenied => 'Cần quyền vị trí để hiển thị địa điểm gần bạn.';

  @override
  String get locationUnavailable => 'Không lấy được vị trí của bạn.';

  @override
  String get exploreNearMe => 'Gần tôi';

  @override
  String get exploreRecent => 'Tìm kiếm gần đây';

  @override
  String get exploreClearRecent => 'Xóa';

  @override
  String get exploreMoreInSection => 'Thêm địa điểm';

  @override
  String get savedNoMatch => 'Không có địa điểm đã lưu phù hợp.';

  @override
  String get aiTitle => 'Trợ lý AI';

  @override
  String get aiSubtitle =>
      'Nhờ TripSense lên kế hoạch cho chuyến đi tiếp theo.';

  @override
  String get aiNewChat => 'Cuộc trò chuyện mới';

  @override
  String get aiChatDefaultTitle => 'Cuộc trò chuyện mới';

  @override
  String get aiEmptyHistory =>
      'Chưa có cuộc trò chuyện nào. Hãy bắt đầu bên dưới.';

  @override
  String get aiRecent => 'Cuộc trò chuyện gần đây';

  @override
  String get aiQuickPrompts => 'Thử hỏi';

  @override
  String get aiPromptDanang => 'Lên lịch trình 3 ngày ở Đà Nẵng';

  @override
  String get aiPromptHoian => 'Quán ăn đường phố ngon ở Hội An';

  @override
  String get aiPromptHue => 'Cuối tuần thư giãn ở Huế';

  @override
  String get aiPromptBudget => 'Chuyến đi tiết kiệm cho 2 người';

  @override
  String get aiInputHint => 'Hỏi về địa điểm, lịch trình, ngân sách…';

  @override
  String get aiSend => 'Gửi';

  @override
  String get aiStop => 'Dừng';

  @override
  String get aiThinking => 'Đang suy nghĩ…';

  @override
  String get aiRename => 'Đổi tên';

  @override
  String get aiRenameTitle => 'Đổi tên cuộc trò chuyện';

  @override
  String get aiDelete => 'Xóa';

  @override
  String get aiDeleteTitle => 'Xóa cuộc trò chuyện này?';

  @override
  String get aiProposalTitle => 'Lịch trình đề xuất';

  @override
  String get aiProposalCreate => 'Lưu thành chuyến đi';

  @override
  String get aiProposalAdd => 'Thêm vào chuyến đi đã liên kết';

  @override
  String get aiProposalApplied => 'Đã lưu vào chuyến đi';

  @override
  String get aiProposalOpenTrip => 'Mở chuyến đi';

  @override
  String aiProposalCreated(String name) {
    return 'Đã tạo chuyến đi: $name';
  }

  @override
  String get aiLinkedTrip => 'Đã liên kết chuyến đi';

  @override
  String get aiPlacesAdd => 'Xem';

  @override
  String get aiLinkTrip => 'Liên kết chuyến đi';

  @override
  String get communityTitle => 'Cộng đồng';

  @override
  String get communitySubtitle =>
      'Câu chuyện và lịch trình từ những người cùng đam mê du lịch.';

  @override
  String get communityFilterAll => 'Tất cả';

  @override
  String get communityFilterPosts => 'Bài viết';

  @override
  String get communityFilterTrips => 'Chuyến đi chia sẻ';

  @override
  String get communityEmpty =>
      'Chưa có bài viết. Hãy là người đầu tiên chia sẻ!';

  @override
  String get communityNewPost => 'Bài viết mới';

  @override
  String get communitySaved => 'Bài viết đã lưu';

  @override
  String get communityTrending => 'Điểm đến thịnh hành';

  @override
  String get communityCreators => 'Người sáng tạo nổi bật';

  @override
  String communityShares(int count) {
    return '$count lượt chia sẻ';
  }

  @override
  String communityFollowers(int count) {
    return '$count người theo dõi';
  }

  @override
  String get communityFollow => 'Theo dõi';

  @override
  String get communityFollowing => 'Đang theo dõi';

  @override
  String get postLike => 'Thích';

  @override
  String get postComment => 'Bình luận';

  @override
  String get postSave => 'Lưu';

  @override
  String get postDelete => 'Xóa bài viết';

  @override
  String get postDeleteTitle => 'Xóa bài viết này?';

  @override
  String get postReport => 'Báo cáo';

  @override
  String get postReportTitle => 'Lý do báo cáo?';

  @override
  String get postReportSent => 'Cảm ơn, chúng tôi sẽ xem xét.';

  @override
  String get reportSpam => 'Spam';

  @override
  String get reportHarassment => 'Quấy rối';

  @override
  String get reportDangerous => 'Nội dung nguy hiểm';

  @override
  String get reportPrivacy => 'Quyền riêng tư';

  @override
  String get reportMisinformation => 'Thông tin sai lệch';

  @override
  String get reportOther => 'Khác';

  @override
  String get postDetailTitle => 'Bài viết';

  @override
  String get postSharedTrip => 'Chuyến đi được chia sẻ';

  @override
  String postSharedTripMeta(String days, String items) {
    return '$days ngày, $items địa điểm';
  }

  @override
  String get postImportTrip => 'Nhập vào chuyến đi của tôi';

  @override
  String get postImportTitle => 'Nhập chuyến đi này';

  @override
  String postImportDone(String name) {
    return 'Đã nhập chuyến đi: $name';
  }

  @override
  String get commentsTitle => 'Bình luận';

  @override
  String get commentsEmpty => 'Chưa có bình luận nào.';

  @override
  String get commentsHint => 'Viết bình luận…';

  @override
  String commentsReplyTo(String name) {
    return 'Đang trả lời $name';
  }

  @override
  String get commentsReply => 'Trả lời';

  @override
  String get commentsSend => 'Đăng';

  @override
  String get composeTitle => 'Tạo bài viết';

  @override
  String get composeHint => 'Chia sẻ câu chuyện chuyến đi của bạn…';

  @override
  String get composeAddPhotos => 'Thêm ảnh';

  @override
  String composeMaxPhotos(int count) {
    return 'Bạn có thể thêm tối đa $count ảnh.';
  }

  @override
  String get composePublish => 'Đăng bài';

  @override
  String get composeEmpty => 'Hãy viết gì đó hoặc thêm ảnh.';

  @override
  String get composeShareTripTitle => 'Chia sẻ chuyến đi';

  @override
  String get composeCaption => 'Chú thích (không bắt buộc)';

  @override
  String get composeVisibility => 'Ai có thể xem';

  @override
  String get composeVisPublic => 'Công khai';

  @override
  String get composeVisUnlisted => 'Chỉ ai có liên kết';

  @override
  String get composeVisPrivate => 'Chỉ mình tôi';

  @override
  String get composeConsent => 'Tôi đồng ý đăng bản sao lịch trình này.';

  @override
  String get composeSharePublish => 'Chia sẻ chuyến đi';

  @override
  String get composePublished => 'Đã đăng.';

  @override
  String get userPostsTitle => 'Du khách';

  @override
  String get userPostsEmpty => 'Người này chưa có bài viết.';

  @override
  String get chatTabAll => 'Tất cả';

  @override
  String get chatTabRequests => 'Tin nhắn chờ';

  @override
  String get chatEmpty =>
      'Chưa có cuộc trò chuyện. Hãy tìm một du khách để chào.';

  @override
  String get chatMessageHint => 'Nhập tin nhắn…';

  @override
  String get chatSeen => 'Đã xem';

  @override
  String chatRequestBanner(String name) {
    return '$name muốn nhắn tin với bạn.';
  }

  @override
  String chatRequestPending(String name) {
    return 'Đang chờ $name chấp nhận tin nhắn.';
  }

  @override
  String get chatDeclined => 'Cuộc trò chuyện đã bị từ chối.';

  @override
  String get chatReported => 'Đã gửi báo cáo.';

  @override
  String get chatOfferAccept => 'Chấp nhận';

  @override
  String get chatOfferDecline => 'Từ chối';

  @override
  String chatOfferStatus(String status) {
    return 'Trạng thái: $status';
  }

  @override
  String get chatOfferAccepted => 'Đã chấp nhận đề nghị.';

  @override
  String get notificationsTitle => 'Thông báo';

  @override
  String get notificationsEmpty => 'Bạn đã xem hết thông báo.';

  @override
  String get notificationsMarkAll => 'Đánh dấu đã đọc tất cả';

  @override
  String get notificationsTripInvite => 'Lời mời chuyến đi';

  @override
  String get notificationsChat => 'Tin nhắn mới';

  @override
  String notificationsChatBody(int count) {
    return '$count tin nhắn chưa đọc';
  }

  @override
  String get notificationsBooking => 'Cập nhật đặt chỗ';

  @override
  String get profileTitle => 'Hồ sơ';

  @override
  String get profileNoBio => 'Chưa có giới thiệu.';

  @override
  String get profileTrips => 'Chuyến đi của tôi';

  @override
  String get profilePosts => 'Bài viết của tôi';

  @override
  String get profileNoTrips => 'Chưa có chuyến đi.';

  @override
  String get profileNoPosts => 'Chưa có bài viết.';

  @override
  String get profileSeeAll => 'Xem tất cả';

  @override
  String get editProfileName => 'Tên hiển thị';

  @override
  String get editProfileBio => 'Giới thiệu';

  @override
  String get editProfileLocation => 'Nơi ở';

  @override
  String get editProfileChangeAvatar => 'Đổi ảnh đại diện';

  @override
  String get editProfileChangeCover => 'Đổi ảnh bìa';

  @override
  String get editProfileSave => 'Lưu thay đổi';

  @override
  String get editProfileSaved => 'Đã cập nhật hồ sơ.';

  @override
  String get editProfileNameRequired => 'Hãy nhập tên hiển thị.';

  @override
  String get settingsTitle => 'Cài đặt';

  @override
  String get settingsLanguageSystem => 'Theo thiết bị';

  @override
  String get settingsTheme => 'Giao diện';

  @override
  String get settingsThemeSystem => 'Theo hệ thống';

  @override
  String get settingsThemeLight => 'Sáng';

  @override
  String get settingsThemeDark => 'Tối';

  @override
  String get settingsPreferences => 'Sở thích du lịch';

  @override
  String get settingsLogoutAllTitle => 'Đăng xuất khỏi mọi thiết bị?';

  @override
  String get settingsLogoutAllBody =>
      'Bạn sẽ phải đăng nhập lại trên mọi thiết bị.';

  @override
  String get settingsAbout => 'Giới thiệu';

  @override
  String settingsVersion(String version) {
    return 'Phiên bản $version';
  }

  @override
  String get passwordCurrent => 'Mật khẩu hiện tại';

  @override
  String get passwordNew => 'Mật khẩu mới';

  @override
  String get passwordConfirm => 'Nhập lại mật khẩu mới';

  @override
  String get passwordMismatch => 'Mật khẩu nhập lại không khớp.';

  @override
  String get passwordTooShort => 'Dùng ít nhất 8 ký tự.';

  @override
  String get passwordRequired => 'Hãy nhập mật khẩu hiện tại.';

  @override
  String get passwordUpdated => 'Đã đổi mật khẩu.';

  @override
  String get passwordGoogleOnly =>
      'Tài khoản này đăng nhập bằng Google nên không có mật khẩu.';

  @override
  String get prefsTitle => 'Sở thích du lịch';

  @override
  String get prefsIntro => 'Những lựa chọn này giúp gợi ý phù hợp hơn với bạn.';

  @override
  String get prefsSave => 'Lưu sở thích';

  @override
  String get prefsSaved => 'Đã lưu sở thích.';

  @override
  String get prefsTravelParty => 'Bạn thường đi cùng ai?';

  @override
  String get prefsBudget => 'Ngân sách';

  @override
  String get prefsStay => 'Kiểu lưu trú';

  @override
  String get prefsFood => 'Ẩm thực';

  @override
  String get prefsActivity => 'Hoạt động';

  @override
  String get supportFaq => 'Câu hỏi thường gặp';

  @override
  String get supportFaq4Q => 'Làm sao đổi ngôn ngữ hoặc giao diện?';

  @override
  String get supportFaq4A => 'Mở Cài đặt từ menu ảnh đại diện.';

  @override
  String get supportContact => 'Liên hệ';

  @override
  String get supportEmail => 'Gửi email hỗ trợ';

  @override
  String get supportTerms => 'Điều khoản & quyền riêng tư';

  @override
  String get supportCases => 'Yêu cầu hỗ trợ của tôi';

  @override
  String get reservationsTitle => 'Đặt chỗ';

  @override
  String get reservationsDiscover => 'Đặt dịch vụ';

  @override
  String get reservationsTabHotels => 'Khách sạn';

  @override
  String get reservationsTabRestaurants => 'Nhà hàng';

  @override
  String get reservationsTabGuides => 'Hướng dẫn viên';

  @override
  String get reservationsTabRentals => 'Thuê đồ';

  @override
  String get reservationsEmpty => 'Bạn chưa đặt gì.';

  @override
  String get reservationsCancel => 'Hủy đặt chỗ';

  @override
  String get reservationsCancelTitle => 'Hủy đặt chỗ này?';

  @override
  String get reservationsCancelled => 'Đã hủy.';

  @override
  String reservationsStatus(String status) {
    return 'Trạng thái: $status';
  }

  @override
  String get reservationsGetHelp => 'Nhờ hỗ trợ';

  @override
  String get hotelsTitle => 'Tìm nơi lưu trú';

  @override
  String get hotelsDestination => 'Điểm đến';

  @override
  String get hotelsDates => 'Nhận / trả phòng';

  @override
  String get hotelsGuests => 'Số khách';

  @override
  String get hotelsRooms => 'Số phòng';

  @override
  String get hotelsSearch => 'Tìm phòng';

  @override
  String get hotelsNone => 'Không còn phòng cho ngày đã chọn.';

  @override
  String hotelsNights(int count) {
    return '$count đêm';
  }

  @override
  String hotelsRoomsLeft(int count) {
    return 'Còn $count phòng';
  }

  @override
  String get hotelsBook => 'Đặt phòng';

  @override
  String get hotelsConfirmTitle => 'Giữ phòng này?';

  @override
  String get hotelsConfirmBody =>
      'Yêu cầu của bạn được gửi tới khách sạn. Sau khi khách sạn xác nhận, bạn thanh toán tại khách sạn.';

  @override
  String get hotelsHoldCreated => 'Đã gửi yêu cầu tới khách sạn.';

  @override
  String get hotelBookingTitle => 'Đơn đặt phòng';

  @override
  String hotelBookingHoldUntil(String time) {
    return 'Chờ khách sạn xác nhận đến $time';
  }

  @override
  String hotelBookingFreeCancel(String time) {
    return 'Hủy miễn phí đến $time';
  }

  @override
  String get hotelBookingTotal => 'Tổng cộng';

  @override
  String get restaurantsTitle => 'Nhà hàng';

  @override
  String get restaurantsSearch => 'Tìm nhà hàng';

  @override
  String get restaurantsNone => 'Không tìm thấy nhà hàng.';

  @override
  String get restaurantMenu => 'Thực đơn';

  @override
  String get restaurantReserve => 'Đặt bàn';

  @override
  String get restaurantDate => 'Ngày';

  @override
  String get restaurantParty => 'Số người';

  @override
  String get restaurantNotes => 'Ghi chú cho nhà hàng';

  @override
  String get restaurantPickSlot => 'Chọn giờ';

  @override
  String get restaurantNoSlots => 'Không còn bàn trong ngày này.';

  @override
  String get restaurantSend => 'Gửi yêu cầu';

  @override
  String get restaurantSent => 'Đã gửi yêu cầu. Nhà hàng sẽ xác nhận sớm.';

  @override
  String get restaurantHours => 'Giờ mở cửa';

  @override
  String restaurantParties(int adults, int children) {
    return '$adults người lớn, $children trẻ em';
  }

  @override
  String get guidesMyRequests => 'Yêu cầu đã gửi';

  @override
  String get guidesTitle => 'Hướng dẫn viên';

  @override
  String get guidesNone => 'Chưa có hướng dẫn viên.';

  @override
  String guidesExperience(int years) {
    return '$years năm kinh nghiệm';
  }

  @override
  String get guidesPackages => 'Gói dịch vụ';

  @override
  String get guidesRequest => 'Yêu cầu gói này';

  @override
  String get guidesPaused => 'Tạm ngưng tiếp nhận';

  @override
  String get guidesLanguages => 'Ngôn ngữ';

  @override
  String get inquiryTitle => 'Gửi yêu cầu tư vấn';

  @override
  String get inquiryGoals => 'Bạn muốn trải nghiệm điều gì?';

  @override
  String get inquiryGoalsRequired => 'Hãy nêu nhu cầu của bạn.';

  @override
  String get inquiryDates => 'Ngày';

  @override
  String get inquiryAdults => 'Người lớn';

  @override
  String get inquiryChildren => 'Trẻ em';

  @override
  String get inquiryDuration => 'Thời lượng (giờ)';

  @override
  String get inquiryBudget => 'Ngân sách (VND)';

  @override
  String get inquirySupport => 'Yêu cầu đặc biệt';

  @override
  String get inquirySend => 'Gửi yêu cầu';

  @override
  String get inquirySent => 'Đã gửi yêu cầu tới hướng dẫn viên.';

  @override
  String get inquiryWithdraw => 'Rút yêu cầu';

  @override
  String get inquiryDetailTitle => 'Yêu cầu tư vấn';

  @override
  String get inquiryMyTitle => 'Yêu cầu hướng dẫn viên của tôi';

  @override
  String get rentalsTitle => 'Thuê đồ';

  @override
  String get rentalsNone => 'Chưa có đồ cho thuê.';

  @override
  String rentalsPerDay(String price) {
    return '$price / ngày';
  }

  @override
  String rentalsDeposit(String price) {
    return 'Đặt cọc $price';
  }

  @override
  String get rentalsBook => 'Thuê';

  @override
  String get rentalsPickup => 'Nhận đồ';

  @override
  String get rentalsReturn => 'Trả đồ';

  @override
  String get rentalsQuantity => 'Số lượng';

  @override
  String get rentalsName => 'Tên của bạn';

  @override
  String get rentalsPhone => 'Số điện thoại';

  @override
  String get rentalsNote => 'Ghi chú (không bắt buộc)';

  @override
  String get rentalsSend => 'Xác nhận thuê';

  @override
  String get rentalsBooked => 'Đã gửi yêu cầu thuê.';

  @override
  String get rentalsInvalid => 'Hãy kiểm tra giờ nhận và trả.';

  @override
  String get supportCasesTitle => 'Yêu cầu hỗ trợ';

  @override
  String get supportCasesNone => 'Bạn chưa có yêu cầu hỗ trợ.';

  @override
  String get supportCaseNew => 'Mô tả vấn đề';

  @override
  String get supportCaseSend => 'Gửi hỗ trợ';

  @override
  String get supportCaseSent => 'Đã gửi yêu cầu hỗ trợ.';

  @override
  String get supportCaseCatPayment => 'Thanh toán / hoàn tiền';

  @override
  String get supportCaseCatDates => 'Đổi ngày hoặc số khách';

  @override
  String get supportCaseCatCheckIn => 'Sự cố nhận phòng';

  @override
  String get supportCaseCatOther => 'Khác';

  @override
  String get supportCaseRequired => 'Hãy mô tả vấn đề.';

  @override
  String get inquiryBudgetMin => 'Từ (VND)';

  @override
  String get inquiryBudgetMax => 'Đến (VND)';

  @override
  String get aiGreeting => 'Bạn muốn đi đâu tiếp theo?';

  @override
  String get postEdit => 'Sửa bài viết';

  @override
  String get voucherAdd => 'Thêm mã giảm giá';

  @override
  String get voucherRemove => 'Bỏ mã';

  @override
  String get voucherTitle => 'Mã giảm giá hiện có';

  @override
  String get voucherNone => 'Hiện chưa có mã giảm giá.';

  @override
  String get voucherApplied => 'Đã áp dụng mã giảm giá.';

  @override
  String get chatLoadEarlier => 'Tải tin nhắn cũ hơn';

  @override
  String get toolsTitle => 'Công cụ chuyến đi';

  @override
  String get toolsChecklist => 'Danh sách chuẩn bị';

  @override
  String get toolsIdeas => 'Ý tưởng';

  @override
  String get toolsReminders => 'Nhắc việc';

  @override
  String get toolsSafety => 'An toàn';

  @override
  String get toolsOpen => 'Checklist, ý tưởng & an toàn';

  @override
  String get checklistAdd => 'Thêm mục';

  @override
  String checklistProgress(int done, int total) {
    return 'Đã xong $done/$total';
  }

  @override
  String get checklistDocuments => 'Giấy tờ';

  @override
  String get checklistClothing => 'Quần áo';

  @override
  String get checklistMedical => 'Sức khỏe';

  @override
  String get checklistTodo => 'Việc cần làm';

  @override
  String get checklistPreset1 => 'Hộ chiếu / CCCD / giấy tờ tùy thân';

  @override
  String get checklistPreset2 => 'Vé và xác nhận đặt phòng';

  @override
  String get checklistPreset3 => 'Bảo hiểm du lịch';

  @override
  String get checklistPreset4 => 'Quần áo hợp thời tiết và đồ bơi';

  @override
  String get checklistPreset5 => 'Áo khoác gió và ô/dù';

  @override
  String get checklistPreset6 => 'Kem chống nắng và thuốc xịt côn trùng';

  @override
  String get checklistPreset7 => 'Thuốc cơ bản và đồ sơ cứu';

  @override
  String get checklistPreset8 => 'Sạc dự phòng và củ sạc';

  @override
  String get checklistPreset9 => 'Tắt thiết bị điện ở nhà';

  @override
  String get checklistPreset10 => 'Chuẩn bị tiền mặt hoặc thanh toán QR';

  @override
  String get ideasAdd => 'Gợi ý hoạt động';

  @override
  String get ideasEmpty => 'Chưa có ý tưởng. Hãy gợi ý ý tưởng đầu tiên.';

  @override
  String get ideasPin => 'Thêm vào ngày';

  @override
  String get ideasPinned => 'Đã thêm vào lịch trình.';

  @override
  String get ideasDelete => 'Xóa';

  @override
  String get remindersIntro =>
      'TripSense chưa gửi được thông báo nhắc việc. Lựa chọn của bạn được lưu trên máy này để dùng khi tính năng ra mắt.';

  @override
  String get commonUndo => 'Hoàn tác';

  @override
  String checklistRemoved(String item) {
    return 'Đã xóa \"$item\"';
  }

  @override
  String get reminders1Day => 'Trước chuyến đi 1 ngày';

  @override
  String get reminders3Days => 'Trước chuyến đi 3 ngày';

  @override
  String get remindersActivity => 'Trước mỗi hoạt động 1 giờ';

  @override
  String get safetyHotlines => 'Số điện thoại khẩn cấp';

  @override
  String get safetyPolice => 'Cảnh sát';

  @override
  String get safetyAmbulance => 'Cấp cứu y tế';

  @override
  String get safetyFire => 'Cứu hỏa và cứu nạn';

  @override
  String get safetyTips => 'Lưu ý an toàn';

  @override
  String get safetyTip1Title => 'Bảo quản giấy tờ';

  @override
  String get safetyTip1Body =>
      'Để bản gốc trong két khách sạn, mang theo bản sao hoặc ảnh chụp.';

  @override
  String get safetyTip2Title => 'Di chuyển';

  @override
  String get safetyTip2Body =>
      'Ưu tiên ứng dụng gọi xe có biển số và giá cước rõ ràng.';

  @override
  String get safetyTip3Title => 'Thời tiết và biển';

  @override
  String get safetyTip3Body =>
      'Chú ý cờ cảnh báo ở bãi biển (cờ đỏ: cấm tắm) và dự báo bão.';

  @override
  String get tripDetailClone => 'Nhân bản chuyến đi';

  @override
  String tripCloneNote(String name) {
    return 'Bản sao từ \"$name\"';
  }

  @override
  String get tripCloneDone => 'Đã nhân bản chuyến đi.';

  @override
  String get aiModel => 'Mô hình AI';

  @override
  String get briefTitle => 'Thông tin chuyến đi';

  @override
  String get briefWhere => 'Đi đâu';

  @override
  String get briefWhen => 'Khi nào';

  @override
  String get briefWho => 'Đi cùng ai';

  @override
  String get briefBudget => 'Ngân sách';

  @override
  String get briefBudgetFlexible => 'Ngân sách linh hoạt';

  @override
  String get briefEdit => 'Chỉnh sửa';

  @override
  String get rentalsStorePickup => 'Nhận tại cửa hàng';

  @override
  String get rentalsDelivery => 'Giao tận nơi';

  @override
  String get rentalsAddress => 'Địa chỉ giao';

  @override
  String rentalsDeliveryFee(String fee) {
    return 'Phí giao $fee';
  }

  @override
  String get postVisibilityUpdated => 'Đã đổi quyền hiển thị.';

  @override
  String get guidesArea => 'Khu vực';

  @override
  String get guidesTopic => 'Chủ đề';

  @override
  String get exploreGreetingGuest => 'Chào mừng đến TripSense';

  @override
  String get exploreHeadline => 'Hôm nay bạn muốn khám phá gì?';

  @override
  String get commonBackHome => 'Về trang Khám phá';

  @override
  String get hotelBookingAwaiting =>
      'Đã gửi yêu cầu. Đang chờ khách sạn xác nhận.';

  @override
  String get hotelBookingConfirmed =>
      'Khách sạn đã xác nhận. Bạn thanh toán tại khách sạn.';

  @override
  String get hotelBookingPayAtHotel => 'Thanh toán tại khách sạn';

  @override
  String get startupSignInInstead => 'Đến màn đăng nhập';

  @override
  String get statusHeld => 'Chờ xác nhận';

  @override
  String get statusConfirmed => 'Đã xác nhận';

  @override
  String get statusCancelled => 'Đã hủy';

  @override
  String get statusExpired => 'Hết hạn';

  @override
  String get statusCheckedIn => 'Đã nhận phòng';

  @override
  String get statusCheckedOut => 'Đã trả phòng';

  @override
  String get statusNoShow => 'Không đến';

  @override
  String get statusPending => 'Đang chờ';

  @override
  String get statusAccepted => 'Đã chấp nhận';

  @override
  String get statusDeclined => 'Bị từ chối';

  @override
  String get statusRejected => 'Bị từ chối';

  @override
  String get statusPaid => 'Đã thanh toán';

  @override
  String get statusCompleted => 'Hoàn thành';

  @override
  String get statusWithdrawn => 'Đã rút';

  @override
  String get statusInUse => 'Đang thuê';

  @override
  String get statusReturned => 'Đã trả';

  @override
  String get statusOpen => 'Đang mở';

  @override
  String get statusAssigned => 'Đang xử lý';

  @override
  String get statusResolved => 'Đã giải quyết';

  @override
  String get tripEditTitle => 'Sửa chuyến đi';

  @override
  String get tripItemEdit => 'Sửa mục';

  @override
  String get hotelsBanner => 'Gửi yêu cầu giữ phòng, trả tiền tại khách sạn.';

  @override
  String get profileSectionAbout => 'Thông tin cá nhân';

  @override
  String get bookingFrom => 'Nhận';

  @override
  String get bookingTo => 'Trả';

  @override
  String get tripToolsShort => 'Chuẩn bị';

  @override
  String get tripShareShort => 'Chia sẻ';

  @override
  String tripStopsCount(int count) {
    return '$count điểm';
  }

  @override
  String get plannerProposalDetails => 'Xem chi tiết từng ngày';

  @override
  String get plannerReplyMore => 'Đọc toàn bộ câu trả lời';

  @override
  String get plannerReplyLess => 'Thu gọn';

  @override
  String get liveTitle => 'Vị trí nhóm';

  @override
  String get liveYou => 'Bạn';

  @override
  String get liveShare => 'Chia sẻ vị trí của tôi';

  @override
  String get liveStop => 'Dừng chia sẻ';

  @override
  String liveSharingBar(int minutes) {
    return 'Bạn đang chia sẻ vị trí, còn $minutes phút';
  }

  @override
  String get liveConsentTitle => 'Chia sẻ vị trí với chuyến đi này?';

  @override
  String get liveConsentWho => 'Chỉ thành viên của chuyến này nhìn thấy.';

  @override
  String get liveConsentDuration =>
      'Việc chia sẻ tự dừng sau khoảng thời gian bạn chọn.';

  @override
  String get liveConsentNoHistory =>
      'Lộ trình của bạn không được lưu. Chỉ giữ vị trí mới nhất trong vài giây.';

  @override
  String get liveConsentProvider =>
      'Để tính thời gian đi, vị trí được gửi tới nhà cung cấp bản đồ và không kèm tên.';

  @override
  String get liveDurationLabel => 'Thời gian chia sẻ';

  @override
  String liveDurationOption(int minutes) {
    return '$minutes phút';
  }

  @override
  String get liveStart => 'Bắt đầu chia sẻ';

  @override
  String get livePermissionDenied =>
      'Chưa có quyền vị trí. Hãy cho phép để chia sẻ.';

  @override
  String get livePermissionForever =>
      'Quyền vị trí đang bị chặn. Hãy bật lại trong Cài đặt của điện thoại.';

  @override
  String get liveServiceOff => 'Định vị đang tắt. Hãy bật định vị rồi thử lại.';

  @override
  String get liveListTitle => 'Ai đang chia sẻ';

  @override
  String get liveEmpty => 'Hiện chưa ai chia sẻ vị trí.';

  @override
  String liveMoving(int speed) {
    return 'Đang đi ~$speed km/h';
  }

  @override
  String get liveStill => 'Đứng yên';

  @override
  String liveAgoSeconds(int seconds) {
    return '$seconds giây trước';
  }

  @override
  String get liveLostSignal => 'Mất tín hiệu';

  @override
  String get liveArrived => 'Đã tới';

  @override
  String get liveCloser => 'Đang lại gần';

  @override
  String get liveFarther => 'Đang xa dần';

  @override
  String get liveEstimate => 'ước tính';

  @override
  String get livePlantFlag => 'Cắm cờ tập trung';

  @override
  String get livePickHint => 'Chạm vào bản đồ để chọn điểm.';

  @override
  String get liveUseMyLocation => 'Dùng vị trí của tôi';

  @override
  String get liveFlagLabelHint => 'Đặt tên điểm (không bắt buộc)';

  @override
  String get liveTravelModeLabel => 'Mọi người sẽ đến bằng gì?';

  @override
  String get liveWalk => 'Đi bộ';

  @override
  String get liveMoto => 'Xe máy';

  @override
  String get liveCar => 'Ô tô';

  @override
  String liveSendFlag(int count) {
    return 'Gửi cho $count thành viên';
  }

  @override
  String get liveRemoveFlag => 'Xóa cờ';

  @override
  String get liveFollowMe => 'Theo dõi vị trí của tôi';

  @override
  String get liveRoutesHide => 'Ẩn đường của tôi';

  @override
  String get liveRoutesShow => 'Hiện đường của tôi';

  @override
  String get liveFitAll => 'Xem cả nhóm';

  @override
  String get liveDaysAll => 'Tất cả';

  @override
  String get liveDaysHidden => 'Ẩn điểm';

  @override
  String liveNoPosition(int count) {
    return '$count điểm chưa có vị trí';
  }

  @override
  String liveRoutesPending(String names) {
    return 'Chưa có đường đi thực tế của $names. Đang thử lại.';
  }

  @override
  String get liveSearchClear => 'Xóa nội dung tìm kiếm';

  @override
  String get liveSearchEmpty => 'Không tìm thấy địa chỉ phù hợp.';

  @override
  String get liveSearchError =>
      'Chưa tìm được địa chỉ lúc này. Bạn vẫn có thể chạm vào bản đồ để chọn điểm.';

  @override
  String get liveSearchHint => 'Gõ ít nhất 3 ký tự.';

  @override
  String get liveSearchLabel => 'Tìm địa chỉ';

  @override
  String get liveSearchLoading => 'Đang tìm…';

  @override
  String liveSearchPicked(String address) {
    return 'Đã chọn: $address';
  }

  @override
  String get liveSearchPlaceholder => 'Số nhà, tên đường hoặc địa điểm';

  @override
  String get liveSearchResolveError =>
      'Không lấy được vị trí của địa chỉ này. Hãy thử địa chỉ khác.';

  @override
  String liveFlagBanner(String name) {
    return '$name cắm cờ tập trung';
  }

  @override
  String liveFlagBannerNamed(String name, String place) {
    return '$name cắm cờ tập trung ở $place';
  }

  @override
  String get liveViewFlag => 'Xem trên bản đồ';

  @override
  String get liveDismiss => 'Đóng';

  @override
  String get liveLoadError => 'Không tải được bản đồ nhóm.';

  @override
  String get liveDisabled => 'Tính năng vị trí nhóm hiện chưa dùng được.';

  @override
  String get liveFlagSent => 'Đã gửi cờ cho cả nhóm.';

  @override
  String get liveFlagRemoved => 'Đã xóa cờ.';

  @override
  String get liveSharingStarted => 'Bạn đang chia sẻ vị trí.';

  @override
  String get liveSharingStopped => 'Đã dừng chia sẻ.';

  @override
  String liveAskGoing(String name, String place) {
    return '$name cắm cờ ở $place. Bạn có đến đó không?';
  }

  @override
  String liveAskGoingNoPlace(String name) {
    return '$name vừa cắm cờ tập trung. Bạn có đến đó không?';
  }

  @override
  String get liveAnswerShareToRoute =>
      'Đã chọn đến đó. Bật chia sẻ vị trí để thấy đường đi.';

  @override
  String get liveAnswerYes => 'Đến đó';

  @override
  String get liveAnswerNo => 'Không';

  @override
  String get liveAnswerGoing => 'Đã chọn đến đó.';

  @override
  String get liveAnswerDeclined => 'Đã chọn không đến.';

  @override
  String get liveStopGoing => 'Bạn đang đến. Bấm để thôi';

  @override
  String get liveStartGoing => 'Bạn không đến. Bấm để đi';

  @override
  String get liveMemberGoing => 'Đang đến cờ';

  @override
  String get liveMemberDeclined => 'Không đến';

  @override
  String get liveMemberPending => 'Chưa trả lời';

  @override
  String get liveFlagTitle => 'Cờ tập trung';

  @override
  String liveFlagBy(String name) {
    return 'Do $name cắm';
  }

  @override
  String get liveMinUnit => 'phút';

  @override
  String get liveHourUnit => 'giờ';

  @override
  String get liveRetry => 'Thử lại';

  @override
  String get liveMemberFallback => 'Thành viên';

  @override
  String get placeShowMore => 'Xem thêm';

  @override
  String get placeShowLess => 'Thu gọn';

  @override
  String get rentalsSearch => 'Tìm xe và đồ du lịch';

  @override
  String get accountViewProfile => 'Xem hồ sơ của bạn';

  @override
  String get exploreExploring => 'Bạn đang khám phá';

  @override
  String tripStartsIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Còn $days ngày',
      one: 'Bắt đầu ngày mai',
      zero: 'Bắt đầu hôm nay',
    );
    return '$_temp0';
  }

  @override
  String get tripUnderway => 'Đang diễn ra';

  @override
  String get tripNameRequired => 'Nhập tên chuyến đi';

  @override
  String get tripDestinationRequired => 'Nhập điểm đến';

  @override
  String get tripDatesRequired => 'Chọn ngày bắt đầu và ngày kết thúc';

  @override
  String get exploreSearchEmpty => 'Gõ tên địa điểm, món ăn hoặc quán cà phê.';

  @override
  String get guideInquiriesEmpty => 'Bạn chưa gửi yêu cầu nào.';

  @override
  String get guideInquiriesBrowse => 'Xem hướng dẫn viên';

  @override
  String get authVerifySubtitleNoEmail =>
      'Nhập mã 6 chữ số trong email của bạn.';

  @override
  String get restaurantNeedTime => 'Chọn giờ để gửi yêu cầu.';

  @override
  String get budgetNote =>
      'Chia từ tổng ngân sách theo số ngày và số người của chuyến đi.';

  @override
  String get budgetChange => 'Sửa ngân sách';

  @override
  String get communityBack => 'Về Cộng đồng';

  @override
  String get validationEmailRequired => 'Nhập email';

  @override
  String get validationPasswordRequired => 'Nhập mật khẩu';

  @override
  String get validationNameRequired => 'Nhập tên hiển thị';

  @override
  String get validationItemTitleRequired => 'Nhập tên hoạt động';

  @override
  String get commonAdd => 'Thêm';

  @override
  String get supportCaseHint => 'Chuyện gì đã xảy ra?';

  @override
  String get prefsEdit => 'Sửa';

  @override
  String get prefsParty => 'Đi cùng';

  @override
  String get profileMyPosts => 'Bài viết của bạn';

  @override
  String get profileStatTrips => 'Chuyến đi';

  @override
  String get profileStatPosts => 'Bài viết';

  @override
  String get profileStatSaved => 'Đã lưu';

  @override
  String get budgetAdd => 'Thêm ngân sách';

  @override
  String get plannerFieldWhere => 'Điểm đến';

  @override
  String get statusSubmitted => 'Đã gửi';

  @override
  String get introTagline => 'Chuyến đi của bạn bắt đầu từ đây';

  @override
  String get plannerGreeting => 'Hôm nay bạn muốn đi đâu?';

  @override
  String plannerGreetingName(String name) {
    return 'Hôm nay bạn muốn đi đâu, $name?';
  }

  @override
  String get plannerGreetingBody =>
      'Kể về chuyến đi bạn muốn, hoặc chọn nhanh vài thông tin bên dưới.';

  @override
  String get plannerPillDays => 'Thời gian';

  @override
  String get plannerPillWho => 'Đi với ai';

  @override
  String plannerPromptPlace(String place) {
    return 'Lên kế hoạch cho chuyến đi $place.';
  }

  @override
  String plannerPromptDays(int days) {
    return 'Chuyến đi kéo dài $days ngày.';
  }

  @override
  String get statusRequested => 'Chờ xác nhận';

  @override
  String get statusInProgress => 'Đang xử lý';

  @override
  String get statusClosed => 'Đã đóng';

  @override
  String get errCodeWrong =>
      'Mã chưa đúng. Kiểm tra lại mã trong email mới nhất.';

  @override
  String get errCodeExpired => 'Mã đã hết hạn. Hãy bấm gửi lại để nhận mã mới.';

  @override
  String get errCodeTooManyTries =>
      'Bạn đã nhập sai quá nhiều lần. Hãy bấm gửi lại để nhận mã mới.';

  @override
  String get errEmailAlreadyVerified =>
      'Email này đã được xác minh. Bạn có thể đăng nhập.';

  @override
  String get errEmailTaken => 'Email này đã có tài khoản. Hãy đăng nhập.';

  @override
  String get formDiscardTitle => 'Bỏ những gì bạn vừa nhập?';

  @override
  String get formDiscard => 'Bỏ';

  @override
  String get formKeepEditing => 'Sửa tiếp';

  @override
  String chatDeclineTitle(String name) {
    return 'Từ chối tin nhắn từ $name?';
  }

  @override
  String get liveOpenSettings => 'Mở Cài đặt';

  @override
  String get rentalsNameNeeded => 'Nhập tên người nhận xe.';

  @override
  String get rentalsPhoneInvalid =>
      'Nhập số điện thoại để bên cho thuê liên hệ bạn.';

  @override
  String get rentalsAddressNeeded => 'Nhập địa chỉ giao xe.';

  @override
  String get tripTravelersInvalid => 'Nhập từ 1 đến 100 người';

  @override
  String get errTripDatesHaveStops =>
      'Đang có điểm trong những ngày bạn định bỏ. Hãy xóa các điểm đó trước rồi đổi ngày.';

  @override
  String get composeWarningDatesHidden =>
      'Chuyến này chưa kết thúc nên ngày và giờ cụ thể sẽ được ẩn.';

  @override
  String get composeWarningPrivateRemoved =>
      'Các thông tin riêng tư trong lịch trình sẽ không xuất hiện trong bài.';

  @override
  String get tripItemTimeInvalid => 'Giờ kết thúc phải sau giờ bắt đầu';

  @override
  String get tripJoinToTrips => 'Về chuyến đi của bạn';

  @override
  String authResendIn(int seconds) {
    return 'Gửi lại mã sau $seconds giây';
  }

  @override
  String get composeDiscardTitle => 'Bỏ bài viết này?';

  @override
  String get composeDiscardBody =>
      'Nội dung và ảnh bạn vừa thêm sẽ không được lưu.';

  @override
  String get composeDiscard => 'Bỏ bài';

  @override
  String get composeKeepWriting => 'Viết tiếp';

  @override
  String tripMemberRemoveTitle(String name) {
    return 'Xóa $name khỏi chuyến đi?';
  }

  @override
  String get tripMemberRemoveBody =>
      'Người này sẽ không xem hay sửa được lịch trình nữa.';

  @override
  String get onbBudgetAmountNeeded => 'Nhập số tiền để tiếp tục';

  @override
  String get onbBudgetTierNeeded => 'Chọn một mức chi tiêu để tiếp tục';

  @override
  String reviewStarLabel(int count) {
    return '$count sao';
  }

  @override
  String pricePerHour(String price) {
    return '$price / giờ';
  }

  @override
  String pricePerDay(String price) {
    return '$price / ngày';
  }

  @override
  String pricePerPerson(String price) {
    return '$price / người';
  }

  @override
  String pricePerGroup(String price) {
    return '$price / nhóm';
  }

  @override
  String stepperDecrease(String label) {
    return 'Giảm $label';
  }

  @override
  String stepperIncrease(String label) {
    return 'Tăng $label';
  }

  @override
  String get plannerFieldDays => 'Đi mấy ngày?';

  @override
  String get plannerFieldWho => 'Đi với ai?';

  @override
  String get plannerFieldBudget => 'Ngân sách';

  @override
  String get plannerOptional => 'Không bắt buộc';

  @override
  String get plannerOtherPlace => 'Nơi khác';

  @override
  String get plannerOtherPlaceField => 'Điểm đến';

  @override
  String plannerDaysCount(int count) {
    return '$count ngày';
  }

  @override
  String get plannerWhoSolo => 'Một mình';

  @override
  String get plannerWhoCouple => 'Cặp đôi';

  @override
  String get plannerWhoFamily => 'Gia đình';

  @override
  String get plannerWhoFriends => 'Bạn bè';

  @override
  String get plannerBudgetLow => 'Tiết kiệm';

  @override
  String get plannerBudgetMid => 'Vừa phải';

  @override
  String get plannerBudgetHigh => 'Thoải mái';

  @override
  String get plannerStartCta => 'Lên lịch trình';

  @override
  String get plannerStartPickFirst => 'Chọn điểm đến để bắt đầu';

  @override
  String plannerPrompt(int days, String place) {
    return 'Lên lịch trình $days ngày ở $place.';
  }

  @override
  String plannerPromptWho(String who) {
    return 'Nhóm đi: $who.';
  }

  @override
  String plannerPromptBudget(String budget) {
    return 'Ngân sách: $budget.';
  }

  @override
  String get plannerRecent => 'Kế hoạch gần đây';

  @override
  String get plannerSeeAll => 'Xem tất cả';

  @override
  String get plannerTryThese => 'Hoặc thử một ý có sẵn';

  @override
  String get plannerBarUnsaved => 'Chưa lưu thành chuyến đi';

  @override
  String get plannerViewDays => 'Xem từng ngày';

  @override
  String get plannerInputHintStart => 'Hỏi TripSense...';

  @override
  String get plannerInputHintPlan => 'Bạn muốn đổi gì?';

  @override
  String get plannerJumpLatest => 'Xuống tin mới nhất';

  @override
  String briefMissing(String fields) {
    return 'Còn thiếu: $fields';
  }

  @override
  String get briefComplete => 'Đã đủ thông tin';

  @override
  String get briefStop => 'Dừng lập kế hoạch này';

  @override
  String get briefStopBody =>
      'Thông tin chuyến đi đã nhập sẽ bị bỏ. Cuộc trò chuyện vẫn được giữ.';

  @override
  String get briefKeep => 'Giữ lại';

  @override
  String get logoutConfirmTitle => 'Đăng xuất?';

  @override
  String get logoutConfirmBody =>
      'Bạn sẽ cần đăng nhập lại để xem chuyến đi và kế hoạch của mình.';

  @override
  String get plannerShowTabs => 'Chuyển trang';

  @override
  String get plannerStarterTitle => 'Hoặc thử hỏi';

  @override
  String get plannerStarter1 => 'Lên lịch 3 ngày 2 đêm ở Đà Nẵng cho 2 người';

  @override
  String get plannerStarter2 => 'Gợi ý một ngày ăn ngon quanh Đà Nẵng';

  @override
  String get plannerStarter3 => 'Lịch cuối tuần biển và cà phê, tiết kiệm';

  @override
  String get reservationsBannerTitle => 'Mọi chỗ bạn đã đặt';

  @override
  String get reservationsBannerBody => 'Phòng, bàn ăn và xe bạn đã đặt.';

  @override
  String get communityBannerTitle => 'Bạn vừa đi đâu?';

  @override
  String get communityBannerBody =>
      'Kể cho mọi người nghe, hoặc chia sẻ lịch trình.';

  @override
  String get hotelsBannerTitle => 'Tìm chỗ ngủ cho chuyến đi';

  @override
  String get calendarBannerTitle => 'Ngày nào đi đâu';

  @override
  String get calendarBannerBody =>
      'Chuyến đi và lịch trình của bạn theo từng ngày.';

  @override
  String get settingsBannerTitle => 'App theo ý bạn';

  @override
  String get settingsBannerBody => 'Giao diện, ngôn ngữ và tài khoản.';

  @override
  String get supportBannerTitle => 'Bạn cần giúp gì?';

  @override
  String get supportBannerBody => 'Câu trả lời nhanh, hoặc nhắn cho TripSense.';

  @override
  String get postItineraryTitle => 'Lịch trình';

  @override
  String get postViewItinerary => 'Xem lịch trình';

  @override
  String get postItineraryUnavailable =>
      'Bài này chỉ có phần tóm tắt, tác giả chưa đăng lịch trình từng ngày.';

  @override
  String get composePickTrip => 'Chọn chuyến đi để chia sẻ';

  @override
  String get composeChangeTrip => 'Đổi chuyến đi';

  @override
  String get composeNoTrips =>
      'Bạn chưa có chuyến đi nào. Tạo chuyến đi ở tab Chuyến đi rồi quay lại đây để chia sẻ.';

  @override
  String get composeItineraryPreview => 'Mọi người sẽ thấy lịch trình này';

  @override
  String get savedAllPlaces => 'Tất cả địa điểm';

  @override
  String get placeSavedIn => 'Đã lưu trong';

  @override
  String get placeSavedChange => 'Thay đổi';

  @override
  String get postItineraryPublish => 'Đăng lịch trình từng ngày';

  @override
  String get postItineraryUpdate => 'Cập nhật lịch trình đã chia sẻ';

  @override
  String get postItineraryConfirm => 'Đồng ý và đăng lịch trình';

  @override
  String get composePhotoType =>
      'Chỉ đăng được ảnh JPG, PNG, WebP hoặc AVIF. Ảnh khác đã được bỏ qua.';

  @override
  String authSocialRejected(String provider) {
    return 'Chưa đăng nhập được bằng $provider. Bạn thử lại sau, hoặc đăng nhập bằng email.';
  }

  @override
  String get authSocialEmailTaken =>
      'Email này đã có tài khoản TripSense. Bạn đăng nhập bằng email và mật khẩu nhé.';
}
