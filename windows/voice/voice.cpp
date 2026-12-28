// Чтение вслух и распознавание текста через WinRT. Вызовы блокирующие: Dart запускает их в отдельном изоляте.
#include <windows.h>

#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Globalization.h>
#include <winrt/Windows.Graphics.Imaging.h>
#include <winrt/Windows.Media.Ocr.h>
#include <winrt/Windows.Media.SpeechSynthesis.h>
#include <winrt/Windows.Storage.Streams.h>

#include <algorithm>
#include <cmath>
#include <fstream>
#include <string>
#include <vector>

using namespace winrt;
using namespace Windows::Media::SpeechSynthesis;
using namespace Windows::Media::Ocr;
using namespace Windows::Graphics::Imaging;
using namespace Windows::Storage::Streams;

namespace {

wchar_t* copy(const std::wstring& s) {
  auto* p = static_cast<wchar_t*>(malloc((s.size() + 1) * sizeof(wchar_t)));
  if (p) memcpy(p, s.c_str(), (s.size() + 1) * sizeof(wchar_t));
  return p;
}

struct Apartment {
  bool own = false;
  Apartment() {
    own = SUCCEEDED(CoInitializeEx(nullptr, COINIT_MULTITHREADED));
  }
  ~Apartment() {
    if (own) CoUninitialize();
  }
};

template <typename F>
wchar_t* guarded(F f) {
  Apartment a;
  try {
    return copy(f());
  } catch (const hresult_error& e) {
    return copy(L"!" + std::wstring(e.message()));
  } catch (...) {
    return copy(L"!unknown");
  }
}

std::wstring flat(std::wstring s) {
  std::replace_if(s.begin(), s.end(), [](wchar_t c) { return c == L'\t' || c == L'\n' || c == L'\r'; }, L' ');
  return s;
}

}  // namespace

extern "C" {

__declspec(dllexport) void koe_free(wchar_t* p) { free(p); }

// Голоса: id \t имя \t язык в каждой строке.
__declspec(dllexport) wchar_t* koe_voices() {
  return guarded([] {
    std::wstring out;
    for (auto const& v : SpeechSynthesizer::AllVoices()) {
      out += std::wstring(v.Id()) + L"\t" + std::wstring(v.DisplayName()) + L"\t" + std::wstring(v.Language()) + L"\n";
    }
    return out;
  });
}

// Записывает речь в WAV. Пустой ответ — успех, «!…» — ошибка.
__declspec(dllexport) wchar_t* koe_speak(const wchar_t* text, const wchar_t* voice, double rate, const wchar_t* path) {
  return guarded([&] {
    SpeechSynthesizer s;
    for (auto const& v : SpeechSynthesizer::AllVoices()) {
      if (v.Id() == voice) s.Voice(v);
    }
    s.Options().SpeakingRate(std::clamp(rate, 0.5, 6.0));
    auto stream = s.SynthesizeTextToStreamAsync(text).get();
    auto size = static_cast<uint32_t>(stream.Size());
    DataReader reader(stream.GetInputStreamAt(0));
    reader.LoadAsync(size).get();
    std::vector<uint8_t> bytes(size);
    reader.ReadBytes(bytes);
    std::ofstream f(path, std::ios::binary);
    f.write(reinterpret_cast<const char*>(bytes.data()), bytes.size());
    if (!f) throw hresult_error(E_FAIL, L"write");
    return std::wstring();
  });
}

__declspec(dllexport) wchar_t* koe_ocr_languages() {
  return guarded([] {
    std::wstring out;
    for (auto const& l : OcrEngine::AvailableRecognizerLanguages()) out += std::wstring(l.LanguageTag()) + L"\n";
    return out;
  });
}

// Строки текста на картинке: x \t y \t ширина \t высота \t -1 или -2 — номер прохода (уверенность Windows не сообщает) \t текст.
__declspec(dllexport) wchar_t* koe_ocr(const uint8_t* data, int32_t length, const wchar_t* language) {
  return guarded([&] {
    auto engine = OcrEngine::TryCreateFromLanguage(Windows::Globalization::Language(language));
    if (!engine) throw hresult_error(E_FAIL, L"no-language");
    InMemoryRandomAccessStream memory;
    DataWriter writer(memory);
    writer.WriteBytes(array_view<const uint8_t>(data, data + length));
    writer.StoreAsync().get();
    writer.DetachStream();
    memory.Seek(0);
    auto decoder = BitmapDecoder::CreateAsync(memory).get();
    const double w = decoder.PixelWidth(), h = decoder.PixelHeight();
    // Мелкий шрифт распознаётся лучше на увеличенной картинке; длинная лента режется на куски с нахлёстом.
    const uint32_t limit = OcrEngine::MaxImageDimension();
    // Одного масштаба мало: на настоящих страницах при 2 пропадают целые облачка, видные при 1,5, и наоборот.
    // Лучший проход для каждого облачка выбирает приложение (mergeOcr).
    std::wstring out;
    double before = 0;
    int pass = -1;
    for (double scale : {w < 1400 ? 1.5 : 1.0, w < 1400 ? 2.0 : 0.75}) {
    if (w * scale > limit) scale = limit / w;
    if (scale == before) break;
    before = scale;
    pass++;
    const uint32_t sw = static_cast<uint32_t>(w * scale), sh = static_cast<uint32_t>(h * scale);
    const uint32_t tile = std::min<uint32_t>(limit, 4000), lap = std::min<uint32_t>(500, tile / 4);
    for (uint32_t top = 0; top < sh;) {
      const uint32_t part = std::min(tile, sh - top);
      BitmapTransform t;
      t.ScaledWidth(sw);
      t.ScaledHeight(sh);
      t.InterpolationMode(BitmapInterpolationMode::Fant);
      t.Bounds({0, top, sw, part});
      auto bmp = decoder
                     .GetSoftwareBitmapAsync(BitmapPixelFormat::Bgra8, BitmapAlphaMode::Premultiplied, t,
                                             ExifOrientationMode::IgnoreExifOrientation,
                                             ColorManagementMode::DoNotColorManage)
                     .get();
      const bool last = top + part >= sh;
      auto found = engine.RecognizeAsync(bmp).get();
      // Заметив наклон, Windows отдаёт рамки на выпрямленной картинке: возвращаем их на место.
      const double turn = found.TextAngle() ? found.TextAngle().Value() * 3.14159265358979 / 180 : 0;
      const double cx = sw / 2.0, cy = part / 2.0, co = std::cos(turn), si = std::sin(turn);
      for (auto const& line : found.Lines()) {
        double x0 = 1e9, y0 = 1e9, x1 = 0, y1 = 0;
        std::wstring text;
        auto flush = [&] {
          if (turn != 0 && !text.empty()) {
            const double dx = (x0 + x1) / 2 - cx, dy = (y0 + y1) / 2 - cy;
            const double hw = (x1 - x0) / 2, hh = (y1 - y0) / 2;
            const double nx = cx + dx * co - dy * si, ny = cy + dx * si + dy * co;
            x0 = nx - hw, x1 = nx + hw, y0 = ny - hh, y1 = ny + hh;
          }
          const double mid = (y0 + y1) / 2;
          // Строка из нахлёста принадлежит тому куску, где она видна целиком и дальше от края.
          if (!text.empty() && (last || mid < part - lap / 2.0) && (top == 0 || mid >= lap / 2.0)) {
            wchar_t head[160];
            swprintf_s(head, L"%.0f\t%.0f\t%.0f\t%.0f\t%d\t", x0 / scale, (y0 + top) / scale, (x1 - x0) / scale,
                       (y1 - y0) / scale, -1 - pass);
            out += head + flat(text) + L"\n";
          }
          x0 = y0 = 1e9;
          x1 = y1 = 0;
          text.clear();
        };
        for (auto const& word : line.Words()) {
          auto r = word.BoundingRect();
          // Широкий просвет — это уже соседнее облачко, а не пробел.
          if (!text.empty() && r.X - x1 > std::max<double>(y1 - y0, r.Height) * 1.4) flush();
          if (!text.empty()) text += L" ";
          text += std::wstring(word.Text());
          x0 = std::min<double>(x0, r.X);
          y0 = std::min<double>(y0, r.Y);
          x1 = std::max<double>(x1, r.X + r.Width);
          y1 = std::max<double>(y1, r.Y + r.Height);
        }
        flush();
      }
      if (last) break;
      top += part - lap;
    }
    }
    return out;
  });
}
}
