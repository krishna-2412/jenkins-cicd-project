pipeline {
    agent any

    environment {
        IMAGE = "myapp:${BUILD_NUMBER}"   // BUILD_NUMBER is built into Jenkins
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm               // pulls the repo this Jenkinsfile lives in
            }
        }

        stage('Build') {
            steps {
                sh 'docker build --build-arg VERSION=$BUILD_NUMBER -t $IMAGE .'
            }
        }

        stage('Test') {
            steps {
                sh '''
                  docker rm -f myapp-test || true
                  docker run -d --name myapp-test -p 8090:80 $IMAGE
                  bash scripts/smoke_test.sh http://localhost:8090
                '''
            }
            post {
                always { sh 'docker rm -f myapp-test || true' }   // clean up the test container
            }
        }

        stage('Deploy') {
            steps {
                sh 'bash scripts/deploy.sh $IMAGE'
            }
        }
    }

    post {
        success { echo "SUCCESS: ${IMAGE} is live on port 8081" }
        failure { echo 'FAILED: check the logs of the red stage above' }
    }
}
