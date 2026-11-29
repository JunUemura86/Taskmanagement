# サーバー（Spring Boot）のコンテナイメージを作る設定
# 2段構成：1段目で jar を作り、2段目は実行に必要な Java（JRE）と jar だけを持つ（イメージが小さくなる）

# --- 1段目：ビルド（JDK 25） ---
FROM eclipse-temurin:25-jdk AS build
WORKDIR /app

# Gradle のメモリを抑える（EC2 はメモリ 1GB）
ENV GRADLE_OPTS="-Xmx512m -Dorg.gradle.jvmargs=-Xmx512m"

# 先に Gradle 本体と依存ライブラリだけを取ってくる（ソースだけ変えたときは、ここが使い回されて速い）
COPY gradlew settings.gradle build.gradle ./
COPY gradle gradle
RUN ./gradlew --no-daemon dependencies > /dev/null

# ソースをコピーして jar を作る（bootJar だけを実行し、テストは走らせない）
COPY config config
COPY src src
RUN ./gradlew --no-daemon bootJar

# --- 2段目：実行（JRE 25） ---
FROM eclipse-temurin:25-jre
WORKDIR /app

# root ではなく、専用のユーザーで動かす
RUN useradd --system --no-create-home app
USER app

COPY --from=build /app/build/libs/backend-0.0.1-SNAPSHOT.jar app.jar

# Java が使うメモリを、コンテナに割り当てたメモリの 75% までにする
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75"

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
