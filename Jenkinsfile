// S15P11C205 CI Pipeline (GitLab CI → Jenkins 변환)
// 원본: .gitlab-ci.yml + backend/JobUp, frontend/jobup_flutter_proto, AI 하위 CI
// 필요 플러그인: GitLab, Docker Pipeline (docker-workflow)

pipeline {
    agent none

    options {
        // 모든 브랜치가 하나의 CI 잡을 공유한다. 새 브랜치 빌드가 진행 중인 dev 빌드를
        // 중단하면 성공 후 CD 트리거까지 도달하지 못하므로, 이전 빌드는 중단하지 않고 대기시킨다.
        disableConcurrentBuilds()
        timestamps()
        buildDiscarder(logRotator(numToKeepStr: '30'))
    }

    // 트리거는 Jenkins 잡 설정(UI)에서 관리 — GitLab webhook + secret token
    // Push Hook은 CI 검증·빌드에서 제외한다. dev push의 CD 호출은 post 블록에서 별도로 처리한다.
    stages {

        stage('Verify') {
            when {
                beforeAgent true
                expression { env.gitlabActionType != 'PUSH' }
            }
            parallel {

                // ───────── backend-test (Spring Boot + MySQL) ─────────
                stage('Backend Test') {
                    when {
                        beforeAgent true
                        anyOf {
                            changeset 'backend/JobUp/**'
                            changeset 'Jenkinsfile'
                            expression { currentBuild.changeSets.isEmpty() }  // 첫 빌드/수동 빌드는 전체 실행
                        }
                    }
                    agent any
                    steps {
                        script {
                            docker.image('mysql:8.4').withRun(
                                '-e MYSQL_DATABASE=jobup ' +
                                '-e MYSQL_USER=jobup_ci ' +
                                '-e MYSQL_PASSWORD=jobup_ci_password ' +
                                '-e MYSQL_ROOT_PASSWORD=root_ci_password'
                            ) { mysql ->
                                docker.image('mysql:8.4').inside("--link ${mysql.id}:mysql") {
                                    sh 'until mysqladmin ping -hmysql -ujobup_ci -pjobup_ci_password --silent; do sleep 2; done'
                                }
                                docker.image('eclipse-temurin:25-jdk').inside(
                                    "--link ${mysql.id}:mysql " +
                                    "-e GRADLE_USER_HOME=${env.WORKSPACE}/.gradle " +
                                    "-e SPRING_DATASOURCE_URL='jdbc:mysql://mysql:3306/jobup?serverTimezone=Asia/Seoul&characterEncoding=UTF-8&allowPublicKeyRetrieval=true&useSSL=false' " +
                                    '-e SPRING_DATASOURCE_USERNAME=jobup_ci ' +
                                    '-e SPRING_DATASOURCE_PASSWORD=jobup_ci_password'
                                ) {
                                    sh '''
                                        cd backend/JobUp
                                        chmod +x gradlew
                                        ./gradlew check --no-daemon
                                    '''
                                }
                            }
                        }
                    }
                    post {
                        always {
                            junit allowEmptyResults: true,
                                  testResults: 'backend/JobUp/build/test-results/test/**/TEST-*.xml'
                            archiveArtifacts allowEmptyArchive: true,
                                  artifacts: 'backend/JobUp/build/reports/tests/test/**'
                        }
                    }
                }

                // ───────── frontend-analyze + frontend-test (Flutter) ─────────
                stage('Frontend Verify') {
                    when {
                        beforeAgent true
                        anyOf {
                            changeset 'frontend/jobup_flutter_proto/**'
                            changeset 'Jenkinsfile'
                            expression { currentBuild.changeSets.isEmpty() }
                        }
                    }
                    agent {
                        docker {
                            image 'ghcr.io/cirruslabs/flutter:3.44.0'
                            args "-u root -e PUB_CACHE=${env.WORKSPACE}/.pub-cache"
                        }
                    }
                    environment { FLUTTER_VERSION = '3.44.6' }
                    steps {
                        sh '''
                            git config --global --add safe.directory "$FLUTTER_HOME"
                            git -C "$FLUTTER_HOME" fetch --depth 1 origin "refs/tags/${FLUTTER_VERSION}:refs/tags/${FLUTTER_VERSION}" || true
                            git -C "$FLUTTER_HOME" checkout --detach --force "$FLUTTER_VERSION"
                            cd frontend/jobup_flutter_proto
                            flutter --version
                            flutter pub get
                            flutter analyze
                            flutter test
                        '''
                    }
                }

                // ───────── ai-test (Python) ─────────
                stage('AI Test') {
                    when {
                        beforeAgent true
                        anyOf {
                            changeset 'AI/**'
                            changeset 'Jenkinsfile'
                            expression { currentBuild.changeSets.isEmpty() }
                        }
                    }
                    agent {
                        docker {
                            image 'python:3.12-slim'
                            args '-u root'
                        }
                    }
                    steps {
                        sh '''
                            export PYTHONPATH="$PWD/AI"
                            export PIP_CACHE_DIR="$PWD/.cache/pip"
                            apt-get update && apt-get install -y --no-install-recommends libgl1 libglib2.0-0 && rm -rf /var/lib/apt/lists/*
                            python --version
                            python -m pip install -r AI/requirements.txt
                            python -m compileall -q AI/app
                            python -m pytest AI/tests -v --junitxml=AI/test-results/junit.xml
                        '''
                    }
                    post {
                        always {
                            junit allowEmptyResults: true, testResults: 'AI/test-results/junit.xml'
                            archiveArtifacts allowEmptyArchive: true, artifacts: 'AI/test-results/**'
                        }
                    }
                }

                stage('Infrastructure Verify') {
                    when {
                        beforeAgent true
                        anyOf {
                            changeset 'infra/aws/**'
                            changeset 'Jenkinsfile.cd'
                            changeset 'Jenkinsfile'
                            expression { currentBuild.changeSets.isEmpty() }
                        }
                    }
                    agent {
                        docker {
                            image 'python:3.12-slim'
                            args '-u root'
                        }
                    }
                    steps {
                        script {
                            if (!validateDeclarativePipeline(path: 'Jenkinsfile.cd')) {
                                error('Jenkinsfile.cd validation failed')
                            }
                        }
                        sh '''
                            export PIP_CACHE_DIR="$PWD/.cache/pip"
                            python --version
                            python -m pip install 'cfn-lint==1.53.3'
                            cfn-lint --version
                            cfn-lint infra/aws/ecs-fargate.yml
                        '''
                    }
                }
            }
        }

        stage('Build') {
            when {
                beforeAgent true
                expression { env.gitlabActionType != 'PUSH' }
            }
            parallel {

                // ───────── backend-build (bootJar) ─────────
                stage('Backend Build') {
                    when {
                        beforeAgent true
                        anyOf {
                            changeset 'backend/JobUp/**'
                            changeset 'Jenkinsfile'
                            expression { currentBuild.changeSets.isEmpty() }
                        }
                    }
                    agent {
                        docker {
                            image 'eclipse-temurin:25-jdk'
                            args "-e GRADLE_USER_HOME=${env.WORKSPACE}/.gradle"
                        }
                    }
                    steps {
                        sh '''
                            cd backend/JobUp
                            chmod +x gradlew
                            ./gradlew bootJar -x test --no-daemon
                        '''
                    }
                    post {
                        success {
                            archiveArtifacts artifacts: 'backend/JobUp/build/libs/*.jar'
                        }
                    }
                }

                // ───────── frontend-build (debug APK) ─────────
                stage('Frontend Build') {
                    when {
                        beforeAgent true
                        anyOf {
                            changeset 'frontend/jobup_flutter_proto/**'
                            changeset 'Jenkinsfile'
                            expression { currentBuild.changeSets.isEmpty() }
                        }
                    }
                    agent {
                        docker {
                            image 'ghcr.io/cirruslabs/flutter:3.44.0'
                            args "-u root -e PUB_CACHE=${env.WORKSPACE}/.pub-cache"
                        }
                    }
                    environment { FLUTTER_VERSION = '3.44.6' }
                    steps {
                        sh '''
                            git config --global --add safe.directory "$FLUTTER_HOME"
                            git -C "$FLUTTER_HOME" fetch --depth 1 origin "refs/tags/${FLUTTER_VERSION}:refs/tags/${FLUTTER_VERSION}" || true
                            git -C "$FLUTTER_HOME" checkout --detach --force "$FLUTTER_VERSION"
                            cd frontend/jobup_flutter_proto
                            flutter --version
                            flutter pub get
                            flutter build apk --debug
                        '''
                    }
                    post {
                        success {
                            archiveArtifacts artifacts: 'frontend/jobup_flutter_proto/build/app/outputs/flutter-apk/app-debug.apk'
                        }
                    }
                }

                stage('AI Agent Image Build') {
                    when {
                        beforeAgent true
                        anyOf {
                            changeset 'AI/app/agent*.py'
                            changeset 'AI/app/config.py'
                            changeset 'AI/app/schemas.py'
                            changeset 'AI/Dockerfile.agent'
                            changeset 'AI/requirements.agent.txt'
                            changeset 'Jenkinsfile'
                            expression { currentBuild.changeSets.isEmpty() }
                        }
                    }
                    agent any
                    steps {
                        sh '''
                            docker build --pull \
                              -f AI/Dockerfile.agent \
                              -t jobup-ai-agent:ci \
                              AI
                        '''
                    }
                }
            }
        }
    }

    post {
        success {
            updateGitlabCommitStatus name: 'jenkins', state: 'success'
            script {
                // Push Hook의 실제 브랜치는 gitlabBranch에 들어온다.
                // Merge Request에서 dev가 source인 경우에는 배포하지 않도록 PUSH만 허용한다.
                def isDevPush = env.gitlabBranch == 'dev' &&
                        (env.gitlabActionType == null || env.gitlabActionType == 'PUSH')
                echo "CD trigger check: action=${env.gitlabActionType ?: 'UNKNOWN'}, branch=${env.gitlabBranch ?: 'UNKNOWN'}"
                if (isDevPush) {
                    build job: 'S15P11C205-deploy/dev-cd', wait: false
                }
            }
        }
        failure { updateGitlabCommitStatus name: 'jenkins', state: 'failed' }
        aborted { updateGitlabCommitStatus name: 'jenkins', state: 'canceled' }
    }
}
