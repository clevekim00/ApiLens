class ProtoProcess {
  bool get connected => false;
  Future<Map<String, dynamic>> call(String executable, String method,
          Map<String, dynamic> params) async =>
      throw UnsupportedError('Protobuf 엔진은 데스크톱에서 사용할 수 있습니다.');
  Future<void> close() async {}
}
