import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app/job_up_app.dart';

export 'src/app/job_up_app.dart';

void main() => runApp(const ProviderScope(child: JobUpApp()));
