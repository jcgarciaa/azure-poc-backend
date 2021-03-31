package poc.demo.lesson;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import javax.persistence.EntityNotFoundException;
import java.util.List;

@Service
public class LessonService {

	@Autowired
	private LessonRepository lessonRepository;

	public List<Lesson> getAllLessons(String courseId) {
		return lessonRepository.findByCourseId(courseId);
	}

	public Lesson getLesson(String id) {
		return lessonRepository.findById(id).orElseThrow(() -> new EntityNotFoundException(id));
	}

	public void addLesson(Lesson lesson) {
		lessonRepository.save(lesson);
	}

	public void updateLesson(Lesson lesson) {
		lessonRepository.save(lesson);
	}

	public void deleteLesson(String id) {
		lessonRepository.deleteById(id);
	}
}
