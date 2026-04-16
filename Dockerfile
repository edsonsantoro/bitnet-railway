FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive
WORKDIR /app

RUN apt-get update && apt-get install -y \
    wget curl git cmake build-essential python3 python3-pip \
    lsb-release software-properties-common gnupg \
    && curl -fsSL https://apt.llvm.org/llvm-snapshot.gpg.key | apt-key add - \
    && add-apt-repository "deb http://apt.llvm.org/jammy/ llvm-toolchain-jammy-18 main" \
    && apt-get update && apt-get install -y clang-18 lld-18 libomp-18-dev \
    && apt-get clean

ENV CC=clang-18
ENV CXX=clang++-18

RUN git clone https://github.com/microsoft/BitNet.git /app/bitnet-repo

WORKDIR /app/bitnet-repo

RUN git submodule update --init --recursive

# Copiar o arquivo bitnet-lut-kernels.h do preset_kernels para include
RUN mkdir -p include && \
    cp preset_kernels/bitnet_b1_58-3B/bitnet-lut-kernels-tl2.h include/bitnet-lut-kernels.h

RUN sed -i 's/int8_t \* y_col = y + col \* by;/const int8_t \* y_col = y + col \* by;/g' src/ggml-bitnet-mad.cpp && \
    sed -i 's/int8_t \* y_col = y + iy \* by;/const int8_t \* y_col = y + iy \* by;/g' src/ggml-bitnet-mad.cpp

RUN mkdir build && cd build \
    && cmake .. -DBITNET_X86_TL2=OFF -DCMAKE_C_COMPILER=clang-18 -DCMAKE_CXX_COMPILER=clang++-18 \
    && make -j2 llama-server

EXPOSE 8080
CMD ["/app/bitnet-repo/build/bin/llama-server", "-m", "/models/model.gguf", "-c", "8192", "--host", "0.0.0.0", "--port", "8080", "--api-key", "SANTORO_SECRET_2026"]
