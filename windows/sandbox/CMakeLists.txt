# Tiến trình trợ giúp chấm bài: biên dịch và chạy mã C++ trong AppContainer + Job Object.
add_executable(cpp_sandbox main.cpp)
target_compile_features(cpp_sandbox PRIVATE cxx_std_17)
target_compile_options(cpp_sandbox PRIVATE /W4 /EHsc /utf-8)
# CRT tĩnh: chạy được trong AppContainer khi tự kiểm tra, không cần cài thêm gì.
target_compile_options(cpp_sandbox PRIVATE "$<IF:$<CONFIG:Debug>,/MTd,/MT>")
target_compile_definitions(cpp_sandbox PRIVATE NOMINMAX)
target_link_libraries(cpp_sandbox PRIVATE userenv.lib advapi32.lib ws2_32.lib)
