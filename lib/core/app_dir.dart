import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Папка данных из параметра `--data=…`: переносная копия со своей базой.
String? customDataDir;

Future<Directory> appDataDir() async => customDataDir == null
    ? getApplicationSupportDirectory()
    : Directory(customDataDir!).create(recursive: true);
