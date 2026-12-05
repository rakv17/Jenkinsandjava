pipeline {
    agent any

    stages {

        stage('Checkout') {
            steps {
                git 'https://github.com/rakv17/Jenkinsandjava.git'
            }
        }

        stage('Build') {
            steps {
                sh 'mvn clean package -DskipTests'
            }
        }

    }
}

