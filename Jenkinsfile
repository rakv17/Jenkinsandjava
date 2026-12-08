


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

        stage('Build, Scan and Push to ECR on Slave') {
            steps {
                script {
                    node('label1') {
                        deleteDir()
                        unstash 'project-source'

                        sh '''
                            echo "Checking Podman..."
                            podman --version

                            echo "Building image..."
                            podman --cgroup-manager=cgroupfs build \
                                -t "$IMAGE_URI" .

                            echo "Exporting image to TAR..."
                            podman save \
                                --format docker-archive \
                                -o image.tar "$IMAGE_URI"

                            echo "Checking Trivy..."
                            /usr/bin/trivy --version

                            echo "Scanning image..."
                            /usr/bin/trivy image \
                                --input image.tar \
                                --exit-code 1 \
                                --severity HIGH,CRITICAL

                            echo "Logging in to ECR..."
                            aws ecr get-login-password \
                                --region "$AWS_REGION" |
                                podman login \
                                --username AWS \
                                --password-stdin "$ECR_REGISTRY"

                            echo "Pushing image to ECR..."
                            podman push "$IMAGE_URI"
                        '''
                    }
                }
            }
        }

        stage('Deploy to EKS') {
            steps {
                sh '''
                    echo "Updating EKS kubeconfig..."

                    /usr/local/bin/kubectl version --client

                    aws eks update-kubeconfig \
                        --region "$AWS_REGION" \
                        --name "$EKS_CLUSTER_NAME"

                    echo "Deploying application..."

                    sed "s|__IMAGE_URI__|$IMAGE_URI|g" \
                        deployment.yaml | /usr/local/bin/kubectl apply -f -

                    echo "Checking deployment rollout..."

                    /usr/local/bin/kubectl rollout status \
                        deployment/test-project1 \
                        --timeout=180s

                    echo "Checking pods..."

                    /usr/local/bin/kubectl get pods

                    echo "Checking services..."

                    /usr/local/bin/kubectl get services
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


