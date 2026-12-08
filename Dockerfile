
FROM docker.io/library/maven:3.8.1-openjdk-8 AS build

WORKDIR /app

COPY pom.xml .
COPY src ./src

RUN mvn clean package -DskipTests

FROM docker.io/library/tomcat:9-jre8-temurin

COPY --from=build /app/target/helloworld-1.0-SNAPSHOT.war \
    /usr/local/tomcat/webapps/helloworld.war

EXPOSE 8080

CMD ["catalina.sh", "run"]
