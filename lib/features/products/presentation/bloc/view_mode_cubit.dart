import 'package:bloc/bloc.dart';

enum ViewMode { list, grid }

class ViewModeCubit extends Cubit<ViewMode> {
  ViewModeCubit() : super(ViewMode.list);

  void toggle() => emit(state == ViewMode.list ? ViewMode.grid : ViewMode.list);
}
