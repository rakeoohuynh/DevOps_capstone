// Pipeline Jenkins: build -> push Docker Hub -> deploy VPS
// Credentials cần tạo trong Jenkins (Manage Jenkins > Credentials):
//   dockerhub  : Username with password (Docker Hub username + access token)
//   vps-ssh    : SSH Username with private key (user ubuntu + private key của VPS)
//   vps-host   : Secret text (IP hoặc domain của VPS)
// Chưa có VPS thì chỉ cần "dockerhub": pipeline vẫn build + push, tự bỏ qua deploy.
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timeout(time: 30, unit: 'MINUTES')
    }

    parameters {
        booleanParam(name: 'DEPLOY', defaultValue: true, description: 'Deploy lên VPS sau khi build (tự bỏ qua nếu chưa có credential vps-host)')
    }

    environment {
        DOCKERHUB = credentials('dockerhub')   // tạo DOCKERHUB_USR / DOCKERHUB_PSW
        IMAGE_TAG = "${env.GIT_COMMIT ? env.GIT_COMMIT.take(7) : env.BUILD_NUMBER}"
        BRANCH    = "${env.BRANCH_NAME ?: (env.GIT_BRANCH ?: 'main').replaceFirst(/^origin\//, '')}"
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                sh 'git log -1 --oneline'
            }
        }

        stage('Check VPS config') {
            when { expression { params.DEPLOY } }
            steps {
                script {
                    try {
                        withCredentials([string(credentialsId: 'vps-host', variable: 'CHECK_HOST')]) {
                            env.DO_DEPLOY = 'true'
                        }
                    } catch (err) {
                        env.DO_DEPLOY = 'false'
                        echo "Bỏ qua deploy, chưa có credential vps-host: ${err.message}"
                    }
                }
            }
        }

        stage('Build images') {
            parallel {
                stage('Backend') {
                    steps {
                        sh '''
                          docker build -t $DOCKERHUB_USR/todo-backend:$IMAGE_TAG \
                                       -t $DOCKERHUB_USR/todo-backend:latest ./backend
                        '''
                    }
                }
                stage('Frontend') {
                    steps {
                        sh '''
                          docker build -t $DOCKERHUB_USR/todo-frontend:$IMAGE_TAG \
                                       -t $DOCKERHUB_USR/todo-frontend:latest ./frontend
                        '''
                    }
                }
            }
        }

        stage('Push Docker Hub') {
            steps {
                sh '''
                  echo "$DOCKERHUB_PSW" | docker login -u "$DOCKERHUB_USR" --password-stdin
                  for svc in backend frontend; do
                    docker push $DOCKERHUB_USR/todo-$svc:$IMAGE_TAG
                    docker push $DOCKERHUB_USR/todo-$svc:latest
                  done
                '''
            }
        }

        stage('Deploy VPS') {
            when { environment name: 'DO_DEPLOY', value: 'true' }
            environment { VPS_HOST = credentials('vps-host') }
            steps {
                sshagent(credentials: ['vps-ssh']) {
                    sh '''
                      ssh -o StrictHostKeyChecking=accept-new ubuntu@$VPS_HOST bash -s <<EOF
                      set -e
                      cd /opt/todo-app
                      git fetch --prune origin
                      git checkout -f "$BRANCH"
                      git reset --hard "origin/$BRANCH"
                      bash scripts/deploy.sh "$DOCKERHUB_USR" "$IMAGE_TAG"
EOF
                    '''
                }
            }
        }

        stage('Health check') {
            when { environment name: 'DO_DEPLOY', value: 'true' }
            environment { VPS_HOST = credentials('vps-host') }
            steps {
                sh '''
                  for i in $(seq 1 10); do
                    curl -fsS "http://$VPS_HOST/api/health" && exit 0
                    sleep 5
                  done
                  exit 1
                '''
            }
        }
    }

    post {
        always {
            sh 'docker logout || true'
        }
        success { echo(env.DO_DEPLOY == 'true' ? 'Build, push và deploy thành công' : 'Build và push thành công (không deploy)') }
        failure { echo 'Pipeline thất bại, xem log các stage ở trên.' }
    }
}
