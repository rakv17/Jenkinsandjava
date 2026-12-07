pipeline {
    agent any

    environment {
        SONAR_HOME = tool 'SonarScanner'

        AWS_REGION = 'eu-north-1'
        AWS_ACCOUNT_ID = '136127963495'
        ECR_REPO_NAME = 'test-project1'

        IMAGE_URI = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPO_NAME}:latest"
    }

    stages {

        stage('SonarQube Scan') {
            steps {
                withSonarQubeEnv('SonarQube') {
                    sh """
                    ${SONAR_HOME}/bin/sonar-scanner \
                    -Dsonar.projectKey=Jenkinsandjava \
                    -Dsonar.projectName=Jenkinsandjava \
                    -Dsonar.sources=.
                    """
                }
            }
        }

        stage('Maven Build') {
            steps {
                sh 'mvn clean package -DskipTests'
            }
        }

        stage('Podman Build') {
            steps {
                sh 'podman build -t ${IMAGE_URI} .'
            }
        }

        stage('Trivy Scan') {
            steps {
                sh 'trivy image ${IMAGE_URI}'
            }
        }
    }
}
