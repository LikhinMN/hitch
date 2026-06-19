import 'package:pico/pico.dart';

import '../models/http_request.dart';
import '../models/http_response.dart';
import '../services/http_service.dart';

typedef AppState = ({
  int picoProbe,
  HttpRequest activeRequest,
  HttpResponse? activeResponse,
  bool isSending,
});

final appStore = Store<AppState>((
  picoProbe: 0,
  activeRequest: HttpRequest(),
  activeResponse: null,
  isSending: false,
));

final _httpService = HttpService();

void incrementProbe() {
  appStore.set((s) => (
    picoProbe: s.picoProbe + 1,
    activeRequest: s.activeRequest,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
  ));
}

void updateActiveRequest(HttpRequest request) {
  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: request,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
  ));
}

Future<void> sendActiveRequest() async {
  final state = appStore.state;
  final url = state.activeRequest.url.trim();
  
  if (state.isSending) return;
  if (url.isEmpty) return;

  // Add scheme if missing
  var finalUrl = url;
  if (!finalUrl.startsWith('http://') && !finalUrl.startsWith('https://')) {
    finalUrl = 'http://\$finalUrl';
    updateActiveRequest(state.activeRequest.copyWith(url: finalUrl));
  }

  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: null,
    isSending: true,
  ));

  final response = await _httpService.send(appStore.state.activeRequest);

  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: response,
    isSending: false,
  ));
}
