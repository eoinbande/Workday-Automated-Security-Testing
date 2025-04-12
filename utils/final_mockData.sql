-- 기존 데이터 전체 삭제
TRUNCATE TABLE "assertions" CASCADE;
TRUNCATE TABLE "security_test_results" CASCADE;

-- pgcrypto 확장 기능 활성화
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 프로젝트별 테스트 데이터 생성
DO $$
DECLARE
  project RECORD;
  test_names TEXT[] := ARRAY['XSS Scan', 'SQL Injection', 'Dependency Check', 'Auth Test', 
                            'API Security', 'Load Test', 'PCI Compliance', 'Code Coverage',
                            'Vulnerability Scan', 'Penetration Test'];
  test_types TEXT[] := ARRAY['Static Analysis', 'Dynamic Analysis', 'Composition Analysis', 
                           'Compliance', 'Penetration Test'];
  test_categories TEXT[] := ARRAY['Security', 'Performance', 'Functional', 'Integration'];
  runners TEXT[] := ARRAY['GitHub Actions', 'Jenkins', 'Azure Pipelines', 'CircleCI', 'GitLab CI'];
  
  test_count INT;
  i INT;
  j INT;
  test_date TIMESTAMP;
  commit_hash TEXT;
  test_result_status TEXT;
  duration FLOAT;
  assertion_status TEXT;
  fail_probability FLOAT;
  time_distribution_factor FLOAT;
  project_start_date TIMESTAMP;
  project_end_date TIMESTAMP;
  used_commit_hashes TEXT[] := ARRAY[]::TEXT[];
BEGIN
  -- 각 프로젝트별로 테스트 데이터 생성
  FOR project IN SELECT id, name FROM "Project" WHERE name IN (
    'E-commerce Platform', 'Healthcare API', 'Mobile Banking App', 
    'IoT Gateway', 'Social Media Analytics', 'Sweng36', 'demo_test_repo_for_sweng'
  ) LOOP
    -- 프로젝트별 테스트 개수 (50-60개)
    test_count := 50 + floor(random() * 11);
    
    -- 프로젝트별 실패 확률 설정 (10%~40% 사이)
    CASE project.name
      WHEN 'E-commerce Platform' THEN fail_probability := 0.25;
      WHEN 'Healthcare API' THEN fail_probability := 0.12;
      WHEN 'Mobile Banking App' THEN fail_probability := 0.18;
      WHEN 'IoT Gateway' THEN fail_probability := 0.30;
      WHEN 'Social Media Analytics' THEN fail_probability := 0.15;
      WHEN 'Sweng36' THEN fail_probability := 0.22;
      WHEN 'demo_test_repo_for_sweng' THEN fail_probability := 0.35;
    END CASE;
    
    -- 프로젝트별 기간 설정 (2025년 2월 이후)
    project_start_date := '2025-02-01'::DATE + (floor(random() * 90) * INTERVAL '1 day');
    project_end_date := project_start_date + (180 + floor(random() * 180)) * INTERVAL '1 day';
    IF project_end_date > NOW() THEN
      project_end_date := NOW();
    END IF;
    
    RAISE NOTICE 'Generating % tests for % (ID: %), Failure rate: %, Period: % to %', 
                 test_count, project.name, project.id, 
                 (fail_probability*100)::INT || '%', 
                 project_start_date, project_end_date;
    
    -- 테스트 데이터 생성
    FOR i IN 1..test_count LOOP
      -- 테스트 날짜 (프로젝트 기간 내)
      time_distribution_factor := (1 - sqrt(1 - random())) * 
        EXTRACT(EPOCH FROM (project_end_date - project_start_date));
      test_date := project_start_date + (time_distribution_factor * INTERVAL '1 second');
      
      -- 고유한 커밋 해시 생성
      LOOP
        commit_hash := encode(gen_random_bytes(10), 'hex');
        EXIT WHEN NOT (commit_hash = ANY(used_commit_hashes));
      END LOOP;
      used_commit_hashes := array_append(used_commit_hashes, commit_hash);
      
      -- 테스트 결과 상태 결정 ('pass' 또는 'fail')
      IF random() < fail_probability THEN
        test_result_status := 'fail';
      ELSE
        test_result_status := 'pass';
      END IF;
      
      -- 테스트 지속 시간 (실패시 더 길게)
      IF test_result_status = 'fail' THEN
        duration := 30 + random() * 270;
      ELSE
        duration := 5 + random() * 55;
      END IF;
      
      -- 테스트 결과 삽입
      BEGIN
        INSERT INTO "security_test_results" (
          "commit_hash", "repository", "branch", "runner", "test_name", 
          "test_type", "test_category", "status", "duration", "vulnerability_found", 
          "projectId", "timestamp"
        ) VALUES (
          commit_hash, project.name, 
          CASE 
            WHEN random() < 0.75 THEN 'main' 
            WHEN random() < 0.95 THEN 'develop' 
            ELSE 'feature-' || floor(random() * 5)::TEXT 
          END,
          runners[1 + floor(random() * array_length(runners, 1))],
          test_names[1 + floor(random() * array_length(test_names, 1))],
          test_types[1 + floor(random() * array_length(test_types, 1))],
          test_categories[1 + floor(random() * array_length(test_categories, 1))],
          test_result_status,
          duration,
          (test_result_status = 'fail'),
          project.id,
          test_date
        );
      EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'Duplicate commit hash detected: %, retrying...', commit_hash;
        CONTINUE;
      END;
      
      -- 각 테스트에 2-3개의 assertion 추가
      FOR j IN 1..(2 + floor(random() * 2)) LOOP
        -- 첫 번째 assertion은 테스트 결과와 동일한 상태
        IF j = 1 THEN
          assertion_status := test_result_status;
        ELSE
          -- 나머지 assertion은 테스트 결과에 따라 다르게 설정
          IF test_result_status = 'fail' THEN
            assertion_status := CASE WHEN random() < 0.3 THEN 'fail' ELSE 'pass' END;
          ELSE
            assertion_status := CASE WHEN random() < 0.05 THEN 'fail' ELSE 'pass' END;
          END IF;
        END IF;
        
        -- assertion 삽입
        INSERT INTO "assertions" (
          "commit_hash", "name", "status", "expected", "actual", 
          "risk", "confidence", "message"
        ) VALUES (
          commit_hash,
          'Assertion ' || j || ' for ' || test_names[1 + floor(random() * array_length(test_names, 1))],
          assertion_status,
          CASE WHEN assertion_status = 'pass' THEN 'No issues' ELSE 'No vulnerabilities' END,
          CASE 
            WHEN assertion_status = 'pass' THEN '0 vulnerabilities' 
            ELSE (1 + floor(random() * 3))::TEXT || ' vulnerabilities found' 
          END,
          CASE WHEN assertion_status = 'fail' THEN 'high' ELSE 'low' END,
          CASE WHEN assertion_status = 'fail' THEN 'high' ELSE 'medium' END,
          CASE 
            WHEN assertion_status = 'fail' THEN 
              CASE floor(random() * 4)
                WHEN 0 THEN 'Security issue detected'
                WHEN 1 THEN 'Validation failed'
                WHEN 2 THEN 'Configuration error'
                ELSE 'Compliance violation'
              END
            ELSE NULL
          END
        );
      END LOOP;
    END LOOP;
  END LOOP;
  
  RAISE NOTICE 'All test data regenerated successfully';
END $$;