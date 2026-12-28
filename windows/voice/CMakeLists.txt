# Голос и распознавание текста средствами Windows: свои модели в приложение не входят.
add_library(koe_voice SHARED voice.cpp)
target_compile_features(koe_voice PRIVATE cxx_std_20)
target_compile_options(koe_voice PRIVATE /EHsc /W3)
target_compile_definitions(koe_voice PRIVATE NOMINMAX UNICODE _UNICODE)
target_link_libraries(koe_voice PRIVATE windowsapp.lib)
