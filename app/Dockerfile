# Etapa 1: compila o programa e baixa o driver JDBC do PostgreSQL.
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /build
COPY pom.xml .
RUN mvn -q -B dependency:copy-dependencies -DincludeScope=runtime -DoutputDirectory=target/dependency
COPY src ./src
RUN mvn -q -B package

# Etapa 2: imagem menor, so com o Java para rodar o menu.
FROM eclipse-temurin:17-jre
WORKDIR /app
COPY --from=build /build/target/xadrez-ep3-1.0.jar app.jar
COPY --from=build /build/target/dependency/ lib/
ENTRYPOINT ["java", "-cp", "app.jar:lib/*", "br.usp.each.xadrez.App"]
