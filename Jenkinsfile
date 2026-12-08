

pipeline {
    agent any

    environment {
        AWS_REGION = 'eu-north-1'
        AWS_ACCOUNT_ID = '136127963495'
        ECR_REPO_NAME = 'test-project1'
        EKS_CLUSTER_NAME = 'test-project1-cluster'

        ECR_REGISTRY = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

        IMAGE_TAG = "${BUILD_NUMBER}"
        IMAGE_URI = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPO_NAME}:${BUILD_NUMBER}"
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('SonarQube Scan') {
            steps {
                script {
                    def sonarHome = tool 'SonarScanner'

                    withSonarQubeEnv('SonarQube') {
                        sh """
                            ${sonarHome}/bin/sonar-scanner \
                            -Dsonar.projectKey=Jenkinsandjava \
                            -Dsonar.projectName=Jenkinsandjava \
                            -Dsonar.sources=.
                        """
                    }
                }
            }
        }

        stage('Maven Build') {
            steps {
                sh 'mvn clean package -DskipTests'
            }
        }

        stage('Stash Source Code') {
            steps {
                stash(
                    name: 'project-source',
                    includes: '**',
                    excludes: '.git/**,target/**'
                )
            }
        }

        stage('Podman Build on Slave') {
            steps {
                script {
                    node('slave 1') {
                        deleteDir()
                        unstash 'project-source'

                        sh '''
                            echo "Checking Podman..."
                            podman --version

                            echo "Building image..."
                            podman --cgroup-manager=cgroupfs build \
                            -t "$IMAGE_URI" .
                        '''
                    }
                }
            }
        }

        stage('Trivy Scan on Slave') {
            steps {
                script {
                    node('slave 1') {
                        sh '''
                            echo "Checking Trivy..."
                            /usr/bin/trivy --version

                            echo "Scanning image..."
                            /usr/bin/trivy image \
                            --exit-code 1 \
                            --severity HIGH,CRITICAL \
                            "$IMAGE_URI"
                        '''
                    }
                }
            }
        }

        stage('Login to ECR on Slave') {
            steps {
                script {
                    node('slave 1') {
                        sh '''
                            aws ecr get-login-password \
                            --region "$AWS_REGION" |
                            podman login \
                            --username AWS \
                            --password-stdin "$ECR_REGISTRY"
                        '''
                    }
                }
            }
        }

        stage('Push Image to ECR from Slave') {
            steps {
                script {
                    node('slave 1') {
                        sh '''
                            podman push "$IMAGE_URI"
                        '''
                    }
                }
            }
        }

        stage('Deploy to EKS') {
            steps {
                sh '''
                    aws eks update-kubeconfig \
                    --region "$AWS_REGION" \
                    --name "$EKS_CLUSTER_NAME"

                    sed "s|__IMAGE_URI__|$IMAGE_URI|g" \
                    k8s/deployment.yaml | kubectl apply -f -

                    kubectl rollout status deployment/java-app \
                    --timeout=180s
                '''
            }
        }
    }

    post {
        success {
            echo 'CI/CD Pipeline completed successfully!'
        }

        failure {
            echo 'CI/CD Pipeline failed. Check Console Output.'
        }
    }
}

