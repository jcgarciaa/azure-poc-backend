package poc.demo.lesson;

import poc.demo.course.Course;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
public class LessonController {
	@Autowired
	private LessonService lessonService;

	@RequestMapping("/topics/{topicId}/courses/{courseId}/lessons")
	public List<Lesson> getAllLessons(@PathVariable String courseId) {
		return lessonService.getAllLessons(courseId);
	}

	@RequestMapping("/topics/{topicId}/courses/{courseId}/lessons/{id}")
	public Lesson getLesson(@PathVariable String id) {
		return lessonService.getLesson(id);
	}

	@RequestMapping(value = "/topics/{topicId}/courses/{courseId}/lessons", method = RequestMethod.POST)
	public void addLesson(@RequestBody Lesson lesson, @PathVariable String courseId) {
		lesson.setCourse(new Course(courseId, "", "", ""));
		lessonService.addLesson(lesson);
	}

	@RequestMapping(value = "/topics/{topicId}/courses/{courseId}/lessons/{id}", method = RequestMethod.PUT)
	public void updateLesson(@RequestBody Lesson lesson, @PathVariable String courseId, @PathVariable String id) {
		lesson.setCourse(new Course(courseId, "", "", ""));
		lessonService.updateLesson(lesson);
	}

	@RequestMapping(value = "/topics/{topicId}/courses/{courseId}/lessons/{id}", method = RequestMethod.DELETE)
	public void deleteLesson(@PathVariable String id) {
		lessonService.deleteLesson(id);
	}

}
