import 'package:flutter/material.dart';

const blue = Color(0xFF415F91);
const blueSoft = Color(0xFFD6E3FF);
const ink = Color(0xFF1A1B20);
const paper = Color(0xFFF9F9FF);
const muted = Color(0xFF45464F);

/// 역할별 강조색 한 벌.
///
/// 구직자와 구인자는 같은 테마를 쓰고 강조색만 갈린다. 회색조·글자색·여백을
/// 공유해야 "다른 앱"이 아니라 "같은 앱의 다른 쪽"으로 읽힌다.
class AppPalette {
  const AppPalette({
    required this.accent,
    required this.accentTint,
    required this.onAccentTint,
    required this.surface,
  });

  /// 앱바 배경·주 버튼·선택 상태에 쓰는 색. 글자가 아니라 면에 깔린다.
  final Color accent;

  /// 칩·배지처럼 강조하되 눌러 둬야 하는 면의 배경.
  final Color accentTint;

  /// [accentTint] 위에 올리는 글자색.
  final Color onAccentTint;

  /// 화면 바탕. 흰색에 강조색을 아주 옅게 섞어 화면 전체가 역할 톤을 띤다.
  final Color surface;

  /// 구직자 — 기존 파랑 그대로.
  static const worker = AppPalette(
    accent: blue,
    accentTint: blueSoft,
    onAccentTint: Color(0xFF17325C),
    surface: paper,
  );

  /// 구인자 — 깊은 자줏빛 붉은 계열.
  ///
  /// 순수한 빨강은 피했다. 앱에는 이미 빨강이 두 가지 뜻으로 쓰인다 —
  /// 입력 오류(`#BA1A1A`)와 남은 자리 부족(`#A53B2A`). 강조색이 그 둘과
  /// 비슷하면 구인자 화면이 통째로 경고처럼 읽힌다. 자주 쪽으로 틀고
  /// 어둡게 눌러 붉은 계열이면서도 경고색과 구분되게 했다.
  ///
  /// 흰 글자 대비 8.68:1이라 앱바처럼 넓은 면에 깔아도 읽힌다.
  static const employer = AppPalette(
    accent: Color(0xFF8C2436),
    accentTint: Color(0xFFF5DDE1),
    onAccentTint: Color(0xFF5F1F2C),
    surface: Color(0xFFFDF7F8),
  );
}

/// 카드·입력칸 경계선. 흰 카드가 paper 배경에 묻히지 않을 만큼만 진하다.
const line = Color(0xFFDCDDE5);

/// 비활성 버튼 바탕. 위에 muted 글씨를 올려도 7:1이 넘게 잡았다.
const disabledFill = Color(0xFFE3E4EA);

/// '신청 조건 미충족'처럼 막힘을 알리는 붉은 글자색. paper 위에서 또렷하게
/// 읽히도록 진하게 잡았다.
const warn = Color(0xFF9C2F20);

/// 달력·시계 다이얼로그에서 시계판과 시·분 칸에 까는 바탕.
///
/// 역할 강조색이 씨앗색이라 그대로 두면 이 면들이 붉게 물든다. 값을 고르는
/// 도구일 뿐이므로 무채색으로 눌러 둔다.
const pickerFill = Color(0xFFEDEEF3);

/// 앱 전체의 글자 크기와 여백 기준값.
///
/// 화면마다 숫자를 흩어 두면 "조금 더 크게"라는 요청 하나에 수십 군데를
/// 고쳐야 한다. 눈에 보이는 크기는 모두 여기에서 정하고, 화면은 이 값을
/// 가져다 쓴다.
abstract final class AppSizing {
  /// 글자 배율의 하한.
  ///
  /// `MediaQuery.textScaler`의 최솟값으로 쓴다. 테마의 fontSize를 직접
  /// 올리지 않고 배율로 두는 이유는, 화면 곳곳에 남아 있는 고정 fontSize까지
  /// 함께 커져야 글자 크기가 한 벌로 맞기 때문이다.
  ///
  /// 기기 글꼴 설정이 이보다 크면 그쪽을 존중한다. 중장년 사용자가 많아
  /// 기본값을 올려 두되, 사용자가 더 키운 선택은 덮어쓰지 않는다.
  static const double minTextScale = 1.30;

  /// 기기 설정을 따르되 레이아웃이 무너지지 않는 상한.
  static const double maxTextScale = 1.8;

  /// 목록·본문의 좌우 여백.
  static const double pageGutter = 28;

  /// 화면 첫 요소 위 여백.
  static const double pageTop = 20;

  /// 화면 마지막 요소 아래 여백.
  static const double pageBottom = 40;

  /// 떠 있는 버튼이 마지막 카드를 가리지 않도록 두는 아래 여백.
  static const double pageBottomFloating = 120;

  /// 카드 안쪽 여백.
  static const double cardPadding = 26;

  /// 목록 항목(ListTile) 안쪽 여백.
  static const double tilePadding = 22;

  /// 카드·항목 사이 간격.
  static const double itemGap = 18;

  /// 하단 내비게이션 높이.
  static const double navBarHeight = 92;

  /// 주요 버튼의 최소 높이.
  static const double buttonHeight = 66;

  /// 목록 화면의 기본 padding.
  static const pagePadding = EdgeInsets.fromLTRB(
    pageGutter,
    pageTop,
    pageGutter,
    pageBottom,
  );

  /// 떠 있는 버튼이 있는 목록 화면의 padding.
  static const pagePaddingFloating = EdgeInsets.fromLTRB(
    pageGutter,
    pageTop,
    pageGutter,
    pageBottomFloating,
  );
}
