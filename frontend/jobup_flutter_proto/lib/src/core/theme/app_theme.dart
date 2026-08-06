import 'package:flutter/material.dart';

const blue = Color(0xFF415F91);
const blueSoft = Color(0xFFD6E3FF);
const ink = Color(0xFF1A1B20);
const paper = Color(0xFFF9F9FF);
const muted = Color(0xFF45464F);

/// 카드·입력칸 경계선. 흰 카드가 paper 배경에 묻히지 않을 만큼만 진하다.
const line = Color(0xFFDCDDE5);

/// 비활성 버튼 바탕. 위에 muted 글씨를 올려도 7:1이 넘게 잡았다.
const disabledFill = Color(0xFFE3E4EA);

/// '신청 조건 미충족'처럼 막힘을 알리는 붉은 글자색. paper 위에서 또렷하게
/// 읽히도록 진하게 잡았다.
const warn = Color(0xFF9C2F20);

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
