import '../constants/app_strings.dart';
import 'app_exception.dart';

String describeError(Object error) => switch (error) {
      NetworkException() => AppStrings.errorNetwork,
      ServerException() => AppStrings.errorServer,
      DataFormatException() => AppStrings.errorFormat,
      StorageException() => AppStrings.errorStorage,
      InvalidDocumentException() => AppStrings.errorInvalidDocument,
      PasswordProtectedException() => AppStrings.errorPassword,
      _ => AppStrings.errorUnknown,
    };
