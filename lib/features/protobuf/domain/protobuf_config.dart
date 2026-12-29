/// Immutable, portable references. Engine session IDs never enter saved requests.
class ProtobufConfig {
  final String? schemaHash;
  final String? requestType;
  final bool decodeResponse;
  final String? responseSchemaHash;
  final String? successType;
  final String? errorType;
  final int timeoutMs;

  const ProtobufConfig(
      {this.schemaHash,
      this.requestType,
      this.decodeResponse = true,
      this.responseSchemaHash,
      this.successType,
      this.errorType,
      this.timeoutMs = 10000});

  ProtobufConfig copyWith(
          {String? schemaHash,
          String? requestType,
          bool? decodeResponse,
          String? responseSchemaHash,
          String? successType,
          String? errorType,
          int? timeoutMs,
          bool clearSchema = false,
          bool clearTypes = false,
          bool clearError = false,
          bool clearResponseSchema = false}) =>
      ProtobufConfig(
          schemaHash: clearSchema ? null : schemaHash ?? this.schemaHash,
          requestType: clearSchema || clearTypes
              ? null
              : requestType ?? this.requestType,
          decodeResponse: decodeResponse ?? this.decodeResponse,
          responseSchemaHash: clearSchema || clearResponseSchema
              ? null
              : responseSchemaHash ?? this.responseSchemaHash,
          successType: clearSchema || clearTypes
              ? null
              : successType ?? this.successType,
          errorType: clearSchema || clearTypes || clearError
              ? null
              : errorType ?? this.errorType,
          timeoutMs: timeoutMs ?? this.timeoutMs);

  Map<String, dynamic> toJson() => {
        'schemaHash': schemaHash,
        'requestType': requestType,
        'decodeResponse': decodeResponse,
        'responseSchemaHash': responseSchemaHash,
        'successType': successType,
        'errorType': errorType,
        'timeoutMs': timeoutMs
      };
  factory ProtobufConfig.fromJson(Map<String, dynamic> json) => ProtobufConfig(
      schemaHash: json['schemaHash'] as String?,
      requestType: json['requestType'] as String?,
      decodeResponse: json['decodeResponse'] as bool? ?? true,
      responseSchemaHash: json['responseSchemaHash'] as String?,
      successType: json['successType'] as String?,
      errorType: json['errorType'] as String?,
      timeoutMs: (json['timeoutMs'] as num?)?.toInt() ?? 10000);
}
