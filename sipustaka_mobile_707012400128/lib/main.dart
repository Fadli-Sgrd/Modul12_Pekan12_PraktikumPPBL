import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'config/app_theme.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/auth_state.dart';
import 'cubits/book_cubit.dart';
import 'cubits/book_state.dart';
import 'cubits/connectivity_cubit.dart';
import 'cubits/loan_cubit.dart';
import 'cubits/loan_state.dart';
import 'cubits/theme_cubit.dart';
import 'pages/home_page.dart';
import 'services/api_service.dart';
import 'services/local_db.dart';
import 'utils/helpers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = LocalDb.instance;
  final savedTheme = await ThemeCubit.loadSavedTheme(db);

  runApp(MyApp(
    db: db,
    api: ApiService(db: db),
    initialThemeMode: savedTheme,
  ));
}

class MyApp extends StatelessWidget {
  final ApiService api;
  final LocalDb db;
  final ThemeMode initialThemeMode;
  final ConnectivityCubit? connectivityCubit;

  MyApp({
    super.key,
    ApiService? api,
    LocalDb? db,
    this.initialThemeMode = ThemeMode.light,
    this.connectivityCubit,
  })  : db = db ?? LocalDb.instance,
        api = api ?? ApiService(db: db ?? LocalDb.instance);

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ThemeCubit(db, initialMode: initialThemeMode),
        ),
        BlocProvider(
          create: (_) => connectivityCubit ?? ConnectivityCubit(),
        ),
        BlocProvider(create: (_) => AuthCubit(api)..checkLogin()),
        BlocProvider(create: (_) => BookCubit(api, db)..loadBooks()),
        BlocProvider(create: (_) => LoanCubit(api, db)),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<AuthCubit, AuthState>(
            listenWhen: (previous, current) =>
                current.message != null ||
                (!previous.isLoggedIn && current.isLoggedIn),
            listener: (context, state) {
              if (!state.isChecking && state.isLoggedIn) {
                context.read<LoanCubit>().loadLoans(userId: state.user?.id);
              }
              if (state.message != null) {
                showMessage(state.message!, isError: state.isError);
              }
            },
          ),
          BlocListener<BookCubit, BookState>(
            listenWhen: (previous, current) => current.message != null,
            listener: (context, state) {
              showMessage(state.message!, isError: state.isError);
            },
          ),
          BlocListener<LoanCubit, LoanState>(
            listenWhen: (previous, current) => current.message != null,
            listener: (context, state) {
              showMessage(state.message!, isError: state.isError);
            },
          ),
          BlocListener<ConnectivityCubit, bool>(
            listenWhen: (previous, current) => previous != current,
            listener: (context, isOnline) {
              if (isOnline) {
                final authCubit = context.read<AuthCubit>();
                authCubit.checkLogin();
                context.read<BookCubit>().syncBooks(notify: true);
                if (authCubit.state.isLoggedIn) {
                  context.read<LoanCubit>().syncLoans();
                }
              } else {
                showMessage(
                  'Anda sedang offline, menampilkan data lokal',
                  isError: true,
                );
              }
            },
          ),
        ],
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) {
            return MaterialApp(
              title: 'SiPustaka',
              debugShowCheckedModeBanner: false,
              scaffoldMessengerKey: messengerKey,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              home: const HomePage(),
            );
          },
        ),
      ),
    );
  }
}
