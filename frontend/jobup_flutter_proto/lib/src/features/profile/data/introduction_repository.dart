abstract interface class IntroductionRepository {
  Future<String> getIntroduction();

  Future<void> updateIntroduction(String introduction);
}
